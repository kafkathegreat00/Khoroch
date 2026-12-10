// ignore_for_file: type=lint
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/expense.dart';
import 'parser.dart';

class GroqResult {
  final List<ParsedEntry> entries;
  final String? error;
  const GroqResult(this.entries, {this.error});
  bool get ok => error == null;
}

/// Groq understands Bangla/Banglish/English money talk.
/// The key is entered by the user in Settings and stored only
/// on the phone — never in code, never in the repo.
class GroqService {
  static const _endpoint =
      'https://api.groq.com/openai/v1/chat/completions';
  static const primaryModel = 'llama-3.3-70b-versatile';
  static const fallbackModel = 'llama-3.1-8b-instant';

  final String apiKey;
  const GroqService(this.apiKey);

  /// Paste artefacts (spaces, newlines, quotes) silently broke keys
  /// in v1 — clean them before every call.
  String get _cleanKey =>
      apiKey.trim().replaceAll(RegExp(r'[\s"\x27]'), '');

  bool get hasKey => _cleanKey.isNotEmpty;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_cleanKey',
        'Content-Type': 'application/json',
      };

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
        .timeout(const Duration(seconds: 20));
  }

  /// Returns null error when the key works, otherwise a real,
  /// human-readable reason (shown in Settings).
  Future<String?> testKey() async {
    if (!hasKey) return 'Paste a key first.';
    if (!_cleanKey.startsWith('gsk_')) {
      return 'That does not look like a Groq key — it should start with gsk_.';
    }
    try {
      var res = await _chat({
        'model': primaryModel,
        'max_tokens': 1,
        'messages': [
          {'role': 'user', 'content': 'hi'},
        ],
      });
      if (res.statusCode == 400) {
        // Model unavailable for this account — try the small one.
        res = await _chat({
          'model': fallbackModel,
          'max_tokens': 1,
          'messages': [
            {'role': 'user', 'content': 'hi'},
          ],
        });
      }
      if (res.statusCode == 200) return null;
      if (res.statusCode == 401) {
        return 'Groq rejected this key (401). Copy it again from console.groq.com.';
      }
      if (res.statusCode == 429) {
        return 'Groq rate limit hit (429). Wait a minute and test again.';
      }
      return _errorFrom(res);
    } catch (e) {
      return 'Could not reach Groq. Check your internet and try again.';
    }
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
1. SELF-CORRECTION: if the user corrects themselves ("na na", "no no", "actually", "sorry", "wait", "bhul", "mane na", "না না", "আসলে"), DISCARD everything before the correction and keep only the final intent. Example: "gari bhara na na na cigarette 60 taka" => one expense, amount 60, note "Cigarette", and since no category fits, newCategoryLabel "Cigarettes", newCategoryIcon "smoking".
2. MULTIPLE ITEMS: "120 rickshaw ar 50 cha" => two expense entries. "cha singara 80 taka" is ONE entry (one amount).
3. AMOUNTS: digits, Bangla digits (১২০), words (pachsho=500, eksho bish=120, dui hajar=2000, der sho=150, arai sho=250), "1.5k"=1500. Ignore quantities that are not money ("2 ta cigarette 40 taka" => amount 40).
4. CATEGORIES: pick the best existing categoryId. If nothing fits, set categoryId to a short slug and newCategoryLabel to a clean English label (e.g. "Cigarettes", "Subscriptions", "Gifts") with newCategoryIcon one of: transport, food, groceries, home, mobile, study, health, gaming, hangout, smoking, shopping, gift, travel, bills, clothes, fitness, pet, work, heart, receipt. Never force a wrong category.
5. DEBTS: "Rahim ke 500 taka dhar dilam" / "lent Rahim 500" => kind debt, direction owedToMe, person Rahim. "Rahim er kach theke 500 dhar nilam" / "I owe Rahim 500" / "Rahim amar kache 500 pabe" => kind debt, direction iOwe. "Rahim amar kach theke 500 pabe" also iOwe. Paying back / receiving back is still a debt entry with the matching direction.
6. DATES: ajke/today=$todayStr, gotokal/yesterday=day before, kalke/tomorrow=day after, "3 din age"=3 days ago. Default today.
7. NOTE: short clean English note, title case, no amount, no date words. "ajke 120 taka rickshaw" => "Rickshaw". Keep proper nouns.
8. If there is genuinely no amount or no money intent, return {"entries":[]}.
9. Never invent amounts. Never explain. JSON only.''';
  }

  Future<GroqResult> parseAll(
      String text, List<CategoryDef> categories) async {
    if (!hasKey) return const GroqResult([], error: 'No Groq key saved.');
    try {
      Map<String, dynamic> payload(String model) => {
            'model': model,
            'temperature': 0,
            'response_format': {'type': 'json_object'},
            'messages': [
              {'role': 'system', 'content': _systemPrompt(categories)},
              {'role': 'user', 'content': text},
            ],
          };
      var res = await _chat(payload(primaryModel));
      if (res.statusCode == 400) {
        res = await _chat(payload(fallbackModel));
      }
      if (res.statusCode != 200) {
        return GroqResult([], error: _errorFrom(res));
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final choices = body['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        return const GroqResult([], error: 'Groq returned nothing.');
      }
      final content =
          (choices.first as Map)['message']['content'] as String;
      final parsed = jsonDecode(content) as Map<String, dynamic>;
      final rawEntries = parsed['entries'] as List<dynamic>? ?? const [];
      final today = DateTime.now();
      final entries = <ParsedEntry>[];
      for (final raw in rawEntries) {
        if (raw is! Map) continue;
        final amount = raw['amount'];
        if (amount is! num || amount <= 0) continue;
        final isDebt = raw['kind'] == 'debt';
        entries.add(ParsedEntry(
          kind: isDebt ? EntryKind.debt : EntryKind.expense,
          amount: amount.toDouble(),
          categoryId:
              (raw['categoryId'] as String?)?.trim().isNotEmpty == true
                  ? raw['categoryId'] as String
                  : 'other',
          newCategoryLabel: raw['newCategoryLabel'] as String?,
          newCategoryIcon: raw['newCategoryIcon'] as String?,
          note: ((raw['note'] as String?)?.trim().isNotEmpty == true)
              ? (raw['note'] as String).trim()
              : cleanNote(text),
          date: DateTime.tryParse(raw['date'] as String? ?? '') ??
              DateTime(today.year, today.month, today.day),
          person: raw['person'] as String?,
          direction: raw['direction'] == 'iOwe'
              ? DebtDirection.iOwe
              : raw['direction'] == 'owedToMe'
                  ? DebtDirection.owedToMe
                  : null,
        ));
      }
      return GroqResult(entries);
    } catch (e) {
      return const GroqResult([],
          error: 'Could not reach Groq. Saved with the offline parser.');
    }
  }
}
