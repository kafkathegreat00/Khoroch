// ignore_for_file: type=lint
import '../models/expense.dart';

/// One thing the user said, understood. An utterance can produce
/// several of these (multiple expenses, a debt, a correction...).
enum EntryKind { expense, debt }

class ParsedEntry {
  final EntryKind kind;
  final double amount;
  final String categoryId;

  /// Set when the AI wants a category that may not exist yet.
  final String? newCategoryLabel;
  final String? newCategoryIcon;
  final String note;
  final DateTime date;
  final String? person;
  final DebtDirection? direction;

  const ParsedEntry({
    required this.kind,
    required this.amount,
    required this.categoryId,
    required this.note,
    required this.date,
    this.newCategoryLabel,
    this.newCategoryIcon,
    this.person,
    this.direction,
  });
}

const _banglaDigits = {
  '০': '0', '১': '1', '২': '2', '৩': '3', '৪': '4',
  '৫': '5', '৬': '6', '৭': '7', '৮': '8', '৯': '9',
};

const _numberWords = <String, double>{
  'ek': 1, 'dui': 2, 'tin': 3, 'char': 4, 'pach': 5, 'panch': 5,
  'choy': 6, 'shat': 7, 'sat': 7, 'at': 8, 'noy': 9, 'dosh': 10,
  'bish': 20, 'trish': 30, 'chollish': 40, 'ponchash': 50,
  'shatty': 60, 'shottor': 70, 'ashi': 80, 'nobboi': 90,
  'eksho': 100, 'sho': 100, 'duisho': 200, 'tinsho': 300,
  'charsho': 400, 'pachsho': 500, 'hajar': 1000, 'ekhajar': 1000,
  'এক': 1, 'দুই': 2, 'তিন': 3, 'চার': 4, 'পাঁচ': 5, 'ছয়': 6,
  'সাত': 7, 'আট': 8, 'নয়': 9, 'দশ': 10, 'বিশ': 20, 'ত্রিশ': 30,
  'চল্লিশ': 40, 'পঞ্চাশ': 50, 'একশো': 100, 'শো': 100,
  'দুইশো': 200, 'তিনশো': 300, 'চারশো': 400, 'পাঁচশো': 500,
  'হাজার': 1000, 'একহাজার': 1000,
};

const _categoryKeywords = <String, List<String>>{
  'transport': [
    'rickshaw', 'riksha', 'রিকশা', 'bus', 'বাস', 'cng', 'সিএনজি',
    'uber', 'pathao', 'bike', 'train', 'ট্রেন', 'launch', 'ভাড়া',
    'vara', 'fare', 'auto', 'মিশুক', 'tempo', 'gari', 'গাড়ি',
  ],
  'food': [
    'khawa', 'khabar', 'খাওয়া', 'খাবার', 'cha', 'চা', 'coffee',
    'biryani', 'বিরিয়ানি', 'burger', 'pizza', 'hotel', 'restaurant',
    'nasta', 'নাস্তা', 'lunch', 'dinner', 'snacks', 'fuchka', 'ফুচকা',
    'singara', 'samosa', 'juice', 'cake', 'misti',
  ],
  'groceries': [
    'bazar', 'বাজার', 'chal', 'চাল', 'dim', 'ডিম', 'mach', 'মাছ',
    'murgi', 'মুরগি', 'shobji', 'সবজি', 'tel', 'তেল', 'grocery',
    'alu', 'peyaj', 'dudh', 'milk',
  ],
  'home': [
    'basha', 'বাসা', 'rent', 'current bill', 'বিদ্যুৎ',
    'gas bill', 'pani bill', 'mess', 'মেস', 'khala', 'খালা',
    'electricity', 'water bill',
  ],
  'mobile': [
    'recharge', 'রিচার্জ', 'flexiload', 'mb', 'internet', 'wifi',
    'mobile', 'মোবাইল', 'sim', 'data pack', 'minutes',
  ],
  'study': [
    'boi', 'বই', 'khata', 'খাতা', 'class', 'ক্লাস', 'exam', 'পরীক্ষা',
    'fee', 'ফি', 'photocopy', 'print', 'college', 'কলেজ', 'tuition',
    'book', 'notebook', 'pen',
  ],
  'health': [
    'oshudh', 'ওষুধ', 'doctor', 'ডাক্তার', 'pharmacy', 'ফার্মেসি',
    'medicine', 'hospital', 'হাসপাতাল', 'treatment',
  ],
  'gaming': [
    'game', 'গেম', 'blood strike', 'diamond', 'topup', 'top up',
    'pubg', 'free fire', 'steam', 'gaming',
  ],
  'hangout': [
    'adda', 'আড্ডা', 'bondhu', 'বন্ধু', 'cinema', 'movie', 'সিনেমা',
    'ghura', 'ঘোরা', 'trip', 'hangout',
  ],
  'smoking': [
    'cigarette', 'sigaret', 'সিগারেট', 'biri', 'বিড়ি', 'smoke',
  ],
};

String normalizeDigits(String input) {
  var out = input;
  for (final entry in _banglaDigits.entries) {
    out = out.replaceAll(entry.key, entry.value);
  }
  return out;
}

/// Self-correction handling: "gari bhara na na na cigarette 60 taka"
/// — everything before the correction marker is discarded, only the
/// final intent survives. Markers: na na / no no / actually / sorry /
/// wait / mane na / bhul / thik kore.
String applyCorrections(String text) {
  final lower = text.toLowerCase();
  final markers = [
    'na na na', 'na na', 'no no no', 'no no', 'actually', 'sorry',
    'wait wait', 'mane na', 'bhul hoise', 'bhul', 'thik kore',
    'না না না', 'না না', 'আসলে', 'ভুল',
  ];
  var cut = -1;
  var cutLen = 0;
  for (final m in markers) {
    final i = lower.lastIndexOf(m);
    if (i > cut) {
      cut = i;
      cutLen = m.length;
    }
  }
  if (cut >= 0) {
    final rest = text.substring(cut + cutLen).trim();
    // Only trust the correction if something real follows it.
    if (rest.length >= 2) return rest;
  }
  return text;
}

double? extractAmount(String text) {
  final normalized = normalizeDigits(text).replaceAll(',', '');
  final digitMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(normalized);
  if (digitMatch != null) {
    var value = double.parse(digitMatch.group(1)!);
    final after = normalized.substring(digitMatch.end).trimLeft();
    if (after.startsWith('hajar') ||
        after.startsWith('হাজার') ||
        after.startsWith('thousand') ||
        after.startsWith('k ')) {
      value *= 1000;
    }
    return value;
  }
  final words = text.toLowerCase().split(RegExp(r'\s+'));
  double total = 0;
  var found = false;
  for (final w in words) {
    final v = _numberWords[w];
    if (v != null) {
      total += v;
      found = true;
    }
  }
  return found ? total : null;
}

String extractCategoryId(String text) {
  final lower = text.toLowerCase();
  for (final entry in _categoryKeywords.entries) {
    for (final kw in entry.value) {
      if (lower.contains(kw)) return entry.key;
    }
  }
  return 'other';
}

DateTime extractDate(String text) {
  final lower = text.toLowerCase();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (lower.contains('gotokal') ||
      lower.contains('গতকাল') ||
      lower.contains('yesterday')) {
    return today.subtract(const Duration(days: 1));
  }
  if (lower.contains('kalke') ||
      lower.contains('কালকে') ||
      lower.contains('tomorrow')) {
    return today.add(const Duration(days: 1));
  }
  final ago = RegExp(r'(\d+)\s*(din|days?)\s*(age|ago)').firstMatch(lower);
  if (ago != null) {
    final n = int.tryParse(ago.group(1)!) ?? 0;
    return today.subtract(Duration(days: n));
  }
  return today;
}

String cleanNote(String text) {
  var note = normalizeDigits(text)
      .replaceAll(RegExp(r'\d+(?:\.\d+)?\s*(taka|tk|টাকা)?'), '')
      .replaceAll(
          RegExp(r'\b(ajke|aaj|gotokal|kalke|today|yesterday)\b',
              caseSensitive: false),
          '')
      .replaceAll(RegExp(r'(আজকে|আজ|গতকাল|কালকে)'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (note.isEmpty) note = text.trim();
  if (note.isEmpty) return 'Expense';
  return note[0].toUpperCase() + note.substring(1);
}

/// Debt detection for the local parser. Returns direction + person
/// guess, or null when it reads like a plain expense.
///  "Rahim ke 500 taka dhar dilam"   -> owedToMe, Rahim
///  "Rahim er kach theke 500 dhar nilam" -> iOwe, Rahim
///  "ami Rahim er kache 500 pai" / "Rahim amar kache 500 pabe"
({DebtDirection direction, String person})? detectDebt(String text) {
  final lower = text.toLowerCase();
  final isDebt = lower.contains('dhar') ||
      lower.contains('ধার') ||
      lower.contains('owe') ||
      lower.contains('loan') ||
      lower.contains('pabe') ||
      lower.contains('পাবে') ||
      lower.contains('pai') ||
      lower.contains('পাই');
  if (!isDebt) return null;

  final iOwe = lower.contains('dhar nilam') ||
      lower.contains('dhar nisi') ||
      lower.contains('ধার নিলাম') ||
      lower.contains('kach theke') ||
      lower.contains('কাছ থেকে') ||
      lower.contains('i owe') ||
      lower.contains('pabe') ||
      lower.contains('পাবে');
  final direction = iOwe ? DebtDirection.iOwe : DebtDirection.owedToMe;

  // Person = first capitalised word that is not a filler, else the
  // word right before ke/er/kache.
  var person = 'Someone';
  final words = text.split(RegExp(r'\s+'));
  const fillers = {
    'ami', 'ajke', 'aaj', 'taka', 'tk', 'dhar', 'dilam', 'nilam',
    'ke', 'er', 'kach', 'kache', 'theke', 'amar', 'pabe', 'pai',
    'i', 'owe', 'lent', 'borrowed', 'from', 'to',
  };
  for (var i = 0; i < words.length; i++) {
    final w = words[i].replaceAll(RegExp('[^A-Za-zঀ-৿]'), '');
    if (w.isEmpty) continue;
    final next = i + 1 < words.length ? words[i + 1].toLowerCase() : '';
    if ((next == 'ke' || next == 'er' || next == 'kache') &&
        !fillers.contains(w.toLowerCase())) {
      person = w;
      break;
    }
  }
  if (person == 'Someone') {
    for (final raw in words) {
      final w = raw.replaceAll(RegExp('[^A-Za-zঀ-৿]'), '');
      if (w.length > 1 &&
          !fillers.contains(w.toLowerCase()) &&
          w[0] == w[0].toUpperCase() &&
          w[0] != w[0].toLowerCase()) {
        person = w;
        break;
      }
    }
  }
  return (direction: direction, person: person);
}

/// Local fallback parser — the app must work with no key, no net.
/// Handles corrections, multiple expenses ("120 rickshaw ar 50 cha"),
/// Bangla digits/words, dates and simple debts.
List<ParsedEntry> parseLocallyAll(String text) {
  final corrected = applyCorrections(text.trim());
  if (corrected.isEmpty) return const [];

  final debt = detectDebt(corrected);
  if (debt != null) {
    final amount = extractAmount(corrected);
    if (amount != null && amount > 0) {
      return [
        ParsedEntry(
          kind: EntryKind.debt,
          amount: amount,
          categoryId: 'other',
          note: cleanNote(corrected),
          date: extractDate(corrected),
          person: debt.person,
          direction: debt.direction,
        ),
      ];
    }
    return const [];
  }

  // Split multi-expense utterances, but only when each side has an
  // amount — otherwise "cha ar singara 80 taka" stays one entry.
  final parts = corrected.split(RegExp(r'\s+(?:ar|and|plus|\+)\s+|,\s*'));
  final entries = <ParsedEntry>[];
  if (parts.length > 1) {
    for (final part in parts) {
      final amount = extractAmount(part);
      if (amount != null && amount > 0) {
        entries.add(ParsedEntry(
          kind: EntryKind.expense,
          amount: amount,
          categoryId: extractCategoryId(part),
          note: cleanNote(part),
          date: extractDate(corrected),
        ));
      }
    }
    if (entries.length > 1) return entries;
    entries.clear();
  }

  final amount = extractAmount(corrected);
  if (amount == null || amount <= 0) return const [];
  return [
    ParsedEntry(
      kind: EntryKind.expense,
      amount: amount,
      categoryId: extractCategoryId(corrected),
      note: cleanNote(corrected),
      date: extractDate(corrected),
    ),
  ];
}
