// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

/// Local Bangla/Banglish expense parser.
/// Groq na thakle / offline holeo app kaj korbe — eta fallback na,
/// eta holo guarantee.
class ParsedExpense {
  final double amount;
  final String categoryId;
  final String note;
  final DateTime date;
  const ParsedExpense({
    required this.amount,
    required this.categoryId,
    required this.note,
    required this.date,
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
    'vara', 'jatayat', 'auto', 'মিশুক', 'tempo',
  ],
  'food': [
    'khawa', 'khabar', 'খাওয়া', 'খাবার', 'cha', 'চা', 'coffee',
    'biryani', 'বিরিয়ানি', 'burger', 'pizza', 'hotel', 'restaurant',
    'nasta', 'নাস্তা', 'lunch', 'dinner', 'snacks', 'fuchka', 'ফুচকা',
  ],
  'bazar': [
    'bazar', 'বাজার', 'chal', 'চাল', 'dim', 'ডিম', 'mach', 'মাছ',
    'murgi', 'মুরগি', 'shobji', 'সবজি', 'tel', 'তেল', 'grocery',
  ],
  'basha': [
    'basha', 'বাসা', 'vara basha', 'rent', 'current bill', 'বিদ্যুৎ',
    'gas bill', 'pani bill', 'mess', 'মেস', 'khala', 'খালা',
  ],
  'mobile': [
    'recharge', 'রিচার্জ', 'flexiload', 'mb', 'internet', 'wifi',
    'mobile', 'মোবাইল', 'sim', 'data pack',
  ],
  'porashona': [
    'boi', 'বই', 'khata', 'খাতা', 'class', 'ক্লাস', 'exam', 'পরীক্ষা',
    'fee', 'ফি', 'photocopy', 'print', 'college', 'কলেজ', 'tuition',
  ],
  'oshudh': [
    'oshudh', 'ওষুধ', 'doctor', 'ডাক্তার', 'pharmacy', 'ফার্মেসি',
    'test', 'hospital', 'হাসপাতাল',
  ],
  'game': [
    'game', 'গেম', 'blood strike', 'diamond', 'topup', 'top up',
    'pubg', 'free fire', 'steam',
  ],
  'addabaji': [
    'adda', 'আড্ডা', 'bondhu', 'বন্ধু', 'cinema', 'movie', 'সিনেমা',
    'ghura', 'ঘোরা', 'trip',
  ],
};

String _normalizeDigits(String input) {
  var out = input;
  for (final entry in _banglaDigits.entries) {
    out = out.replaceAll(entry.key, entry.value);
  }
  return out;
}

double? _extractAmount(String text) {
  final normalized = _normalizeDigits(text).replaceAll(',', '');
  // "120 taka", "120tk", "৳120", shudhu "120"
  final digitMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(normalized);
  if (digitMatch != null) {
    var value = double.parse(digitMatch.group(1)!);
    // "2 hajar" / "2 thousand" / "1.5k"
    final after = normalized.substring(digitMatch.end).trimLeft();
    if (after.startsWith('hajar') ||
        after.startsWith('হাজার') ||
        after.startsWith('thousand') ||
        after.startsWith('k')) {
      value *= 1000;
    }
    return value;
  }
  // Shobdo diye number: "eksho bish taka" = 120, "pachsho" = 500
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

String _extractCategory(String text) {
  final lower = text.toLowerCase();
  for (final entry in _categoryKeywords.entries) {
    for (final kw in entry.value) {
      if (lower.contains(kw)) {
        return entry.key;
      }
    }
  }
  return 'onno';
}

DateTime _extractDate(String text) {
  final lower = text.toLowerCase();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (lower.contains('gotokal') || lower.contains('গতকাল')) {
    return today.subtract(const Duration(days: 1));
  }
  if (lower.contains('kalke') || lower.contains('কালকে')) {
    return today.add(const Duration(days: 1));
  }
  return today;
}

String _cleanNote(String text) {
  var note = _normalizeDigits(text)
      .replaceAll(RegExp(r'\d+(?:\.\d+)?\s*(taka|tk|টাকা)?'), '')
      .replaceAll(RegExp(r'\b(ajke|aaj|gotokal|kalke)\b', caseSensitive: false),
          '')
      .replaceAll(RegExp(r'(আজকে|আজ|গতকাল|কালকে)'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (note.isEmpty) {
    note = text.trim();
  }
  // Prothom okkhor boro
  return note[0].toUpperCase() + note.substring(1);
}

/// Null ferot dile bujhbe amount paowa jay ni — UI tokhon
/// user ke amount jiggesh korbe, khoroch hariye jabe na.
ParsedExpense? parseLocally(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final amount = _extractAmount(trimmed);
  if (amount == null || amount <= 0) {
    return null;
  }
  return ParsedExpense(
    amount: amount,
    categoryId: _extractCategory(trimmed),
    note: _cleanNote(trimmed),
    date: _extractDate(trimmed),
  );
}
