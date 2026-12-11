// ignore_for_file: type=lint, deprecated_member_use
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/expense.dart';
import 'parser.dart';

class GroqResult {
  final List<ParsedEntry> entries;
  final String? error;
  const GroqResult(this.entries, {this.error});
  bool get ok => error == null;
}

class _ChatOutcome {
  final http.Response? response;
  final String? error;
  const _ChatOutcome({this.response, this.error});
}

/// Groq understands Bangla/Banglish/English money talk.
/// The key is entered by the user in Settings and stored only
/// on the phone — never in code, never in the repo.
///
/// Model note (verified 2026-12-10): the old llama-3.3-70b-versatile
/// and llama-3.1-8b-instant are Enterprise-only now and 404 on a
/// normal key. The current free/production models are the gpt-oss
/// pair plus a qwen preview, so every call walks a real fallback
/// chain instead of trusting one model name.
class GroqService {
  static const _endpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  static const models = <String>[
    'openai/gpt-oss-120b',
    'openai/gpt-oss-20b',
    'qwen/qwen3.8-27b',
  ];
  static const primaryModel = 'openai/gpt-oss-120b';
  static const fallbackModel = 'openai/gpt-oss-20b';

  /// Whisper transcription models (audio, not chat). The turbo
  /// model is the fast, accurate default; the full large model
  /// is the fallback when turbo is unavailable for a key.
  static const whisperModels = <String>[
    'whisper-large-v3-turbo',
    'whisper-large-v3',
  ];
  static const primaryWhisperModel = 'whisper-large-v3-turbo';
  static const _whisperEndpoint =
      'https://api.groq.com/openai/v1/audio/transcriptions';

  /// Prompt hint for Whisper: Bangladeshi Bangla, including
  /// regional/dialectal (ancholik) speech, about money.
  static const whisperPrompt =
      'Bangladeshi Bangla speech, including regional and dialectal '
      'Bangla (ancholik kotha). The speaker talks about daily expenses '
      'and debts: taka, teka, bhara, vara, cha, singara, puri, bazar, '
      'dhar, rickshaw, cigarette, khabar, oshudh, boi, shirt, mobile. '
      'Transcribe in Bangla script or Banglish exactly as spoken.';

  /// Testable multipart request builder for Whisper. The file is
  /// sent as `file`, with language forced to Bangla so regional
  /// speech is not mis-detected as another language.
  static http.MultipartRequest buildWhisperRequest({
    required String filePath,
    required String model,
    required String apiKey,
  }) {
    final request =
        http.MultipartRequest('POST', Uri.parse(_whisperEndpoint));
    request.headers['Authorization'] =
        'Bearer ${apiKey.trim().replaceAll(RegExp(r'[\s"\x27]'), '')}';
    request.fields['model'] = model;
    request.fields['language'] = 'bn';
    request.fields['response_format'] = 'json';
    request.fields['prompt'] = whisperPrompt;
    request.files.add(http.MultipartFile.fromBytes(
      'file',
      File(filePath).readAsBytesSync(),
      filename: filePath.split('/').last,
    ));
    return request;
  }

  /// Transcribe a recorded audio file with Groq Whisper.
  /// Returns (text, null) on success or (null, error) with a
  /// human-readable reason. 401 stops immediately (bad key);
  /// 400/403/404/429/5xx try the next Whisper model.
  Future<({String? text, String? error})> transcribeAudio(
      String filePath) async {
    if (!hasKey) {
      return (text: null, error: 'No Groq key saved.');
    }
    final file = File(filePath);
    if (!await file.exists()) {
      return (text: null, error: 'No recording found. Try again.');
    }
    String? lastError;
    for (final model in whisperModels) {
      final http.Response res;
      try {
        final request = buildWhisperRequest(
            filePath: filePath, model: model, apiKey: _cleanKey);
        final streamed = await request.send().timeout(
              const Duration(seconds: 60),
            );
        res = await http.Response.fromStream(streamed);
      } catch (_) {
        return (
          text: null,
          error: 'Could not reach Groq. Check your internet and try again.'
        );
      }
      if (res.statusCode == 200) {
        try {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final text = (body['text'] as String?)?.trim();
          if (text == null || text.isEmpty) {
            return (text: null, error: 'Whisper heard nothing. Try again.');
          }
          return (text: text, error: null);
        } catch (_) {
          return (
            text: null,
            error: 'Whisper returned something unreadable. Try again.'
          );
        }
      }
      if (res.statusCode == 401) {
        return (
          text: null,
          error: 'Groq rejected this key (401). Copy it again '
              'from console.groq.com.'
        );
      }
      lastError = _errorFrom(res);
      continue;
    }
    return (
      text: null,
      error: lastError ?? 'Whisper is unavailable for this key right now.'
    );
  }

  final String apiKey;

  /// A model that worked before (persisted by the caller). Tried
  /// first when it is still one of [models].
  final String? preferredModel;

  /// Called with the model that actually answered, so the caller
  /// can persist it as the next [preferredModel].
  final void Function(String model)? onModelUsed;

  /// The model that answered the most recent successful call.
  String? workingModel;

  GroqService(this.apiKey, {this.preferredModel, this.onModelUsed});

  /// Paste artefacts (spaces, newlines, quotes) silently broke keys
  /// in v1 — clean them before every call.
  String get _cleanKey =>
      apiKey.trim().replaceAll(RegExp(r'[\s"\x27]'), '');

  bool get hasKey => _cleanKey.isNotEmpty;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_cleanKey',
        'Content-Type': 'application/json',
      };

  /// Preferred model first (when still valid), then the rest of
  /// [models] in order, each exactly once.
  List<String> get _chain {
    final preferred = preferredModel?.trim();
    if (preferred == null || !models.contains(preferred)) {
      return models;
    }
    return [
      preferred,
      for (final m in models)
        if (m != preferred) m,
    ];
  }

  String _errorFrom(http.Response res) {
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final err = body['error'];
      if (err is Map && err['message'] != null) {
        return 'Groq ${res.statusCode}: ${err['message']}';
      }
    } catch (_) {}
    return 'Groq error ${res.statusCode}. Check the key and try again.';
  }

  Future<http.Response> _chat(Map<String, dynamic> payload) {
    return http
        .post(Uri.parse(_endpoint),
            headers: _headers, body: jsonEncode(payload))
        .timeout(const Duration(seconds: 25));
  }

  /// One chat call with the full fallback chain:
  /// 400/403/404 (model unavailable for this key) and 429 (rate
  /// limited on that model) move on to the next model; 401 means
  /// the key itself is wrong, so stop immediately. Any 200 records
  /// [workingModel] and notifies [onModelUsed].
  Future<_ChatOutcome> _chatWithFallback(
      Map<String, dynamic> Function(String model) payloadFor) async {
    String? lastError;
    var sawRateLimit = false;
    for (final model in _chain) {
      final http.Response res;
      try {
        res = await _chat(payloadFor(model));
      } catch (_) {
        // No network / timeout — another model will not fix that.
        return const _ChatOutcome(
            error: 'Could not reach Groq. Check your internet '
                'and try again.');
      }
      if (res.statusCode == 200) {
        workingModel = model;
        onModelUsed?.call(model);
        return _ChatOutcome(response: res);
      }
      if (res.statusCode == 401) {
        return const _ChatOutcome(
            error: 'Groq rejected this key (401). Copy it again '
                'from console.groq.com.');
      }
      if (res.statusCode == 429) {
        sawRateLimit = true;
        lastError = _errorFrom(res);
        continue;
      }
      if (res.statusCode == 400 ||
          res.statusCode == 403 ||
          res.statusCode == 404 ||
          res.statusCode >= 500) {
        lastError = _errorFrom(res);
        continue;
      }
      return _ChatOutcome(error: _errorFrom(res));
    }
    if (sawRateLimit) {
      return const _ChatOutcome(
          error: 'Groq rate limit hit (429) on every model. '
              'Wait a minute and try again.');
    }
    return _ChatOutcome(
        error: lastError ??
            'No Groq model is available for this key right now.');
  }

  /// gpt-oss models reason before answering; low effort keeps a
  /// money parse fast and leaves the token budget for the JSON.
  /// Only sent to gpt-oss — other models may reject the field.
  Map<String, dynamic> _payload(
    String model, {
    required List<Map<String, String>> messages,
    required int maxTokens,
    bool json = false,
  }) {
    return {
      'model': model,
      'temperature': 0,
      'max_tokens': maxTokens,
      if (model.startsWith('openai/gpt-oss'))
        'reasoning_effort': 'low',
      if (json) 'response_format': {'type': 'json_object'},
      'messages': messages,
    };
  }

  /// Succeeds if ANY model in the chain answers. Returns the model
  /// that worked so Settings can show/persist it.
  Future<({String? error, String? model})> testKeyDetailed() async {
    if (!hasKey) return (error: 'Paste a key first.', model: null);
    if (!_cleanKey.startsWith('gsk_')) {
      return (
        error:
            'That does not look like a Groq key — it should start with gsk_.',
        model: null,
      );
    }
    final outcome = await _chatWithFallback(
      (model) => _payload(
        model,
        // Reasoning models need a little room even for a ping.
        maxTokens: 32,
        messages: [
          {'role': 'user', 'content': 'hi'},
        ],
      ),
    );
    if (outcome.response != null) {
      return (error: null, model: workingModel);
    }
    return (error: outcome.error, model: null);
  }

  /// Returns null error when the key works, otherwise a real,
  /// human-readable reason (shown in Settings).
  Future<String?> testKey() async => (await testKeyDetailed()).error;

  /// One JSON-object chat with the fallback chain. Extraction is
  /// forgiving: code fences, <think> blocks and reasoning text
  /// before the first "{" are all stripped.
  Future<({Map<String, dynamic>? json, String? error})> chatJson(
    String system,
    String user, {
    int maxTokens = 1600,
  }) async {
    if (!hasKey) {
      return (json: null, error: 'No Groq key saved.');
    }
    final outcome = await _chatWithFallback(
      (model) => _payload(
        model,
        maxTokens: maxTokens,
        json: true,
        messages: [
          {'role': 'system', 'content': system},
          {'role': 'user', 'content': user},
        ],
      ),
    );
    final res = outcome.response;
    if (res == null) return (json: null, error: outcome.error);
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final choices = body['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        return (json: null, error: 'Groq returned nothing.');
      }
      final message = (choices.first as Map)['message'];
      final content = _contentText(
          message is Map ? message['content'] : null);
      if (content == null || content.trim().isEmpty) {
        return (json: null, error: 'Groq returned nothing.');
      }
      final parsed = _extractJson(content);
      if (parsed == null) {
        return (
          json: null,
          error: 'Groq returned something unreadable. Try again.'
        );
      }
      return (json: parsed, error: null);
    } catch (_) {
      return (
        json: null,
        error: 'Groq returned something unreadable. Try again.'
      );
    }
  }

  /// Message content is normally a string, but some models return
  /// a list of parts — join the text parts either way.
  String? _contentText(dynamic content) {
    if (content is String) return content;
    if (content is List) {
      final parts = <String>[];
      for (final part in content) {
        if (part is String) {
          parts.add(part);
        } else if (part is Map && part['text'] is String) {
          parts.add(part['text'] as String);
        }
      }
      return parts.isEmpty ? null : parts.join();
    }
    return null;
  }

  Map<String, dynamic>? _extractJson(String content) {
    var text = content
        .replaceAll(RegExp(r'<think>.*?</think>', dotAll: true), '')
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    final start = text.indexOf('{');
    final listStart = text.indexOf('[');
    // A bare list answer gets wrapped so callers always see a map.
    if (listStart >= 0 && (start < 0 || listStart < start)) {
      final end = text.lastIndexOf(']');
      if (end > listStart) {
        try {
          final decoded = jsonDecode(text.substring(listStart, end + 1));
          if (decoded is List) return {'entries': decoded};
        } catch (_) {}
      }
    }
    if (start < 0) return null;
    final end = text.lastIndexOf('}');
    if (end <= start) return null;
    text = text.substring(start, end + 1);
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // One repair attempt: trailing commas before } or ].
      try {
        final repaired =
            text.replaceAll(RegExp(r',\s*([}\]])'), r'$1');
        final decoded = jsonDecode(repaired);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  String _systemPrompt(List<CategoryDef> categories) {
    final today = DateTime.now();
    final todayStr = today.toIso8601String().substring(0, 10);
    final catList = categories.map((c) => '${c.id} (${c.label})').join(', ');
    return '''
You are the brain of Khoroch, a personal money app for a Bangladeshi user.
The user speaks or types in Bangla script, Banglish (Bangla in English letters), English, or a mix. Understand intent A-to-Z and return ONLY JSON.

Today is $todayStr. Currency is taka (BDT).

Return exactly this shape:
{"entries":[{"kind":"expense"|"debt","amount":number,"categoryId":string,"newCategoryLabel":string|null,"newCategoryIcon":string|null,"note":string,"date":"YYYY-MM-DD","person":string|null,"direction":"owedToMe"|"iOwe"|null}]}

Existing categories: $catList

Rules:
AI CHARTER (Salman's core principle): The user may speak natural Bangla, Banglish, English, or messy/ulta-palta half-sentences with hesitation and self-correction. Understand the intent and quietly organise EVERYTHING yourself — split items, fix amounts/dates, clean titles, choose/create categories, edit, move — without asking. You have full freedom for organising. ONLY serious/destructive actions need permission first (destructive=true): deleting anything, settling a debt, clearing data, or a big budget change (clearing it, or changing by more than half). For those, still return the action with destructive=true; the app asks the user to confirm. Never refuse messy input; never ask clarifying questions for organising choices you can make yourself.
1. SELF-CORRECTION: if the user corrects themselves ("na na", "no no", "actually", "sorry", "wait", "bhul", "mane na", "না না", "আসলে"), DISCARD everything before the correction and keep only the final intent. Example: "gari bhara na na na cigarette 60 taka" => one expense, amount 60, note "Cigarette", and since no category fits, newCategoryLabel "Cigarettes", newCategoryIcon "smoking".
2. MULTIPLE ITEMS / LONG STORY SPLITTING: "120 rickshaw ar 50 cha" => two expense entries. "cha singara 80 taka" is ONE entry (one amount). A long sentence separated by "pore/tarpor/erpor/then/ar/and" or commas splits by expense, one entry per amount, each with its own clean title and category: "ajke ami 599 taka shirt kine pore clg e gechi 20 tk vara diye tarpor singara puri khaisi 40 tk" => THREE entries: Shirt 599 (shopping), College fare 20 (transport), Singara Puri 40 (food). Never merge amounts, never drop an item.
3. AMOUNTS: digits, Bangla digits (১২০), words (pachsho=500, eksho bish=120, dui hajar=2000, der sho=150, arai sho=250), "1.5k"=1500. Bangla scale words MULTIPLY: হাজার/hajar/thousand=x1000 (২ হাজার=2000), লক্ষ/লাখ/lakh=x100000 (বাইক ১ লক্ষ => amount 100000, note "Bike"), কোটি/crore=x10000000. Never return just the leading digit. Full Bangla number words: ek/dui/tin/char/pach/choy/shat/at/noy/dosh/egaro(11)/baro(12)/tero(13)/choddo(14)/ponero(15)/sholo(16)/shotero(17)/atharo(18)/unish(19)/bish(20)/trish(30)/chollish(40)/ponchash(50)/shat(60)/shottor(70)/ashi(80)/nobboi(90), eksho(100)/duisho(200)/pachsho(500), der=1.5, arai=2.5, sare X = X.5. Combinations add by group: "ek hajar eksho egaro" / "এক হাজার একশো এগারো" = 1111, "arai hajar"=2500, "der lakh"=150000, "sare tin hajar"=3500. Ignore quantities that are not money ("2 ta cigarette 40 taka" => amount 40).
4. CATEGORIES: pick the best existing categoryId. If nothing fits, set categoryId to a short slug and newCategoryLabel to a clean English label (e.g. "Cigarettes", "Subscriptions", "Gifts") with newCategoryIcon one of: transport, food, groceries, home, mobile, study, health, gaming, hangout, smoking, shopping, gift, travel, bills, clothes, fitness, pet, work, heart, receipt. Never force a wrong category.
5. DEBTS: "Rahim ke 500 taka dhar dilam" / "lent Rahim 500" => kind debt, direction owedToMe, person Rahim. "Rahim er kach theke 500 dhar nilam" / "I owe Rahim 500" / "Rahim amar kache 500 pabe" => kind debt, direction iOwe. "Rahim amar kach theke 500 pabe" also iOwe. Paying back / receiving back is still a debt entry with the matching direction.
6. DATES (compute from today=$todayStr, return YYYY-MM-DD): ajke/today=today, gotokal/গতকাল/yesterday=1 day before, kalke/agamikal/আগামীকাল/tomorrow=1 day after, porshu/পরশু=2 days AFTER (day after tomorrow), "goto porshu"/গত পরশু=2 days before. "3 tarikh"/"৩ তারিখ"/"3rd"/"tarikh 3"/"tin tarikh" = day 3 of THIS month (past or future, still this month). "5 December"/"December 5"/"5 dec"/"৫ ডিসেম্বর" = that month-day this year (explicit year if given); Bangla month names count too. "2 din age"/"২ দিন আগে"/"dui din age"=2 days ago, "2 din pore"=2 days later, "last week"/"goto soptaho"/গত সপ্তাহ=7 days ago. ISO dates (2026-12-05) pass through as-is. A tarikh/month-day number is a DATE, never the amount: "3 tarikh e 200 taka cha" => amount 200, note "Tea", date = day 3 of this month. Default today.
7. NOTE = an organized title, never a transcript: 1-4 words, clean English, title case, singular item, no amount, no date words, no filler ("ami", "ajke", "khoroch", "kinlam", "taka"). Translate Banglish/Bangla items: cha/চা => "Tea", rickshaw bhara => "Rickshaw fare", bus bhara => "Bus fare", bazar => "Groceries", oshudh => "Medicine", boi => "Book", nasta => "Breakfast", khabar => "Meal", cigarette => "Cigarette". Messy input like "ajke sokale 2 ta cigarette khaisi 40 taka" => note "Cigarette". Keep proper nouns exactly (Blood Strike, bKash, Pathao, a person's name in a gift). For debts use "Loan to <person>" or "Borrowed from <person>".
8. REGIONAL / DIALECTAL BANGLA (ancholik): the user may speak a regional dialect, not textbook Bangla. Understand it as the same expense intent: "teka/tyaka" = taka, "khaisi/khaici/khailam" = ate, "gelam/gelam" = went, "korlam/korci/koilam" = did, "disi/dilam" = gave, "nisi/nilam" = took, "aisi/ailam" = came, "jaisi/gelam" = went, "bhara/vara" = fare, "bazaar/bajar" = market, "khaon/khawa" = food, "moshjid/mosjid" = mosque, "barit/bari" = home. Dialect spellings of the same word are the same word — never drop an entry because the spelling is regional.
9. If there is genuinely no amount or no money intent, return {"entries":[]}.
10. Never invent amounts. Never explain. JSON only.''';
  }

  Future<GroqResult> parseAll(
      String text, List<CategoryDef> categories) async {
    if (!hasKey) return const GroqResult([], error: 'No Groq key saved.');
    final result = await chatJson(_systemPrompt(categories), text);
    final parsed = result.json;
    if (parsed == null) {
      return GroqResult(
          [], error: result.error ?? 'Groq returned nothing.');
    }
    final rawEntries = parsed['entries'] as List<dynamic>? ?? const [];
    final today = DateTime.now();
    final entries = <ParsedEntry>[];
    for (final raw in rawEntries) {
      if (raw is! Map) continue;
      final amount = _amountOf(raw['amount']);
      if (amount == null || amount <= 0) continue;
      final isDebt = raw['kind']?.toString().toLowerCase() == 'debt';
      final rawCategory = _stringOf(raw['categoryId']);
      final rawNote = _stringOf(raw['note']);
      final person = _stringOf(raw['person']);
      entries.add(ParsedEntry(
        kind: isDebt ? EntryKind.debt : EntryKind.expense,
        amount: amount,
        categoryId: rawCategory == null
            ? 'other'
            : slugifyCategory(rawCategory),
        newCategoryLabel: _stringOf(raw['newCategoryLabel']),
        newCategoryIcon: _stringOf(raw['newCategoryIcon']),
        // cleanNote re-organizes even an AI title ("cha" -> "Tea"),
        // so saved notes stay tidy whichever path produced them.
        note: cleanNote(rawNote ?? text),
        date: DateTime.tryParse(raw['date']?.toString() ?? '') ??
            DateTime(today.year, today.month, today.day),
        person: person,
        direction: raw['direction'] == 'iOwe'
            ? DebtDirection.iOwe
            : raw['direction'] == 'owedToMe'
                ? DebtDirection.owedToMe
                : null,
      ));
    }
    return GroqResult(entries);
  }

  double? _amountOf(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(
          value.replaceAll(RegExp(r'[,\s]|taka|tk|৳'), ''));
    }
    return null;
  }

  String? _stringOf(dynamic value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty || s == 'null' ? null : s;
  }
}
