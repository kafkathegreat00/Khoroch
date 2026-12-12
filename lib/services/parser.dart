// ignore_for_file: type=lint, deprecated_member_use
import '../models/expense.dart';

/// One thing the user typed, understood. An utterance can produce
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
  final String wallet;
  final bool isIncome;
  final bool isTransfer;
  final String? counterWallet;
  final double confidence;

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
    this.wallet = 'Cash',
    this.isIncome = false,
    this.isTransfer = false,
    this.counterWallet,
    this.confidence = 0.9,
  });

  ParsedEntry copyWith({
    double? amount,
    String? categoryId,
    String? note,
    DateTime? date,
    String? wallet,
    bool? isIncome,
  }) =>
      ParsedEntry(
        kind: kind,
        amount: amount ?? this.amount,
        categoryId: categoryId ?? this.categoryId,
        newCategoryLabel: newCategoryLabel,
        newCategoryIcon: newCategoryIcon,
        note: note ?? this.note,
        date: date ?? this.date,
        person: person,
        direction: direction,
        wallet: wallet ?? this.wallet,
        isIncome: isIncome ?? this.isIncome,
        isTransfer: isTransfer,
        counterWallet: counterWallet,
        confidence: confidence,
      );
}

const _banglaDigits = {
  '০': '0',
  '১': '1',
  '২': '2',
  '৩': '3',
  '৪': '4',
  '৫': '5',
  '৬': '6',
  '৭': '7',
  '৮': '8',
  '৯': '9',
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
  // 11-19 and remaining tens, Bangla + romanised
  'egaro': 11, 'baro': 12, 'tero': 13, 'choddo': 14, 'ponero': 15,
  'sholo': 16, 'shotero': 17, 'atharo': 18, 'unish': 19,
  'ekush': 21, 'baish': 22, 'teish': 23, 'chobbish': 24,
  'pochish': 25, 'chabbish': 26, 'shataish': 27, 'ataish': 28,
  'untirish': 29, 'ektirish': 31, 'botirish': 32, 'tetirish': 33,
  'choutirish': 34, 'poitirish': 35, 'chottirish': 36,
  'shaitirish': 37, 'atirish': 38, 'unochollish': 39,
  'ekchollish': 41, 'biyallish': 42, 'tetallish': 43,
  'chuallish': 44, 'poitallish': 45, 'chechollish': 46,
  'shatchollish': 47, 'atollish': 48, 'unoponchash': 49,
  'ekanno': 51, 'bahanno': 52, 'tippanno': 53, 'chuanno': 54,
  'ponchanno': 55, 'chappanno': 56, 'shatanno': 57, 'atanno': 58,
  'unoshait': 59, 'ekshatti': 61, 'bashatti': 62, 'teshatti': 63,
  'choushatti': 64, 'poishatti': 65, 'cheshatti': 66,
  'shatshatti': 67, 'atshatti': 68, 'unoshattor': 69,
  'ekattor': 71, 'bahattor': 72, 'tihattor': 73, 'chuhattor': 74,
  'pochattor': 75, 'chihattor': 76, 'shatattor': 77, 'atattor': 78,
  'unoashi': 79, 'ekashi': 81, 'birashi': 82, 'tirashi': 83,
  'churashi': 84, 'pochashi': 85, 'chiyashi': 86, 'shatashi': 87,
  'atashi': 88, 'unonobboi': 89, 'ekanobboi': 91, 'biranobboi': 92,
  'tiranobboi': 93, 'churanobboi': 94, 'pochanobboi': 95,
  'chiyanobboi': 96, 'shatanobboi': 97, 'atanobboi': 98,
  'nirannobboi': 99,
  'এগারো': 11, 'বারো': 12, 'তেরো': 13, 'চৌদ্দ': 14, 'পনেরো': 15,
  'ষোলো': 16, 'সতেরো': 17, 'আঠারো': 18, 'ঊনিশ': 19,
  'একুশ': 21, 'বাইশ': 22, 'তেইশ': 23, 'চব্বিশ': 24, 'পঁচিশ': 25,
  'ছাব্বিশ': 26, 'সাতাশ': 27, 'আঠাশ': 28, 'ঊনত্রিশ': 29,
  'একত্রিশ': 31, 'বত্রিশ': 32, 'তেত্রিশ': 33, 'চৌত্রিশ': 34,
  'পঁয়ত্রিশ': 35, 'ছত্রিশ': 36, 'সাঁইত্রিশ': 37, 'আটত্রিশ': 38,
  'ঊনচল্লিশ': 39, 'একচল্লিশ': 41, 'বিয়াল্লিশ': 42, 'তেতাল্লিশ': 43,
  'চুয়াল্লিশ': 44, 'পঁয়তাল্লিশ': 45, 'ছেচল্লিশ': 46,
  'সাতচল্লিশ': 47, 'আটচল্লিশ': 48, 'ঊনপঞ্চাশ': 49,
  'একান্ন': 51, 'বাহান্ন': 52, 'তিপ্পান্ন': 53, 'চুয়ান্ন': 54,
  'পঞ্চান্ন': 55, 'ছাপ্পান্ন': 56, 'সাতান্ন': 57, 'আটান্ন': 58,
  'ঊনষাট': 59, 'ষাট': 60, 'একষট্টি': 61, 'বাষট্টি': 62,
  'তেষট্টি': 63, 'চৌষট্টি': 64, 'পঁয়ষট্টি': 65, 'ছেষট্টি': 66,
  'সাতষট্টি': 67, 'আটষট্টি': 68, 'ঊনসত্তর': 69, 'সত্তর': 70,
  'একাত্তর': 71, 'বাহাত্তর': 72, 'তিয়াত্তর': 73, 'চুয়াত্তর': 74,
  'পঁচাত্তর': 75, 'ছিয়াত্তর': 76, 'সাতাত্তর': 77, 'আটাত্তর': 78,
  'ঊনআশি': 79, 'আশি': 80, 'একাশি': 81, 'বিরাশি': 82,
  'তিরাশি': 83, 'চুরাশি': 84, 'পঁচাশি': 85, 'ছিয়াশি': 86,
  'সাতাশি': 87, 'আটাশি': 88, 'ঊননব্বই': 89, 'নব্বই': 90,
  'একানব্বই': 91, 'বিরানব্বই': 92, 'তিরানব্বই': 93, 'চুরানব্বই': 94,
  'পঁচানব্বই': 95, 'ছিয়ানব্বই': 96, 'সাতানব্বই': 97, 'আটানব্বই': 98,
  'নিরানব্বই': 99, 'ছয়শো': 600, 'সাতশো': 700,
  'আটশো': 800, 'নয়শো': 900,
  'der': 1.5, 'দেড়': 1.5, 'arai': 2.5, 'আড়াই': 2.5,
};

const _categoryKeywords = <String, List<String>>{
  'salary': ['salary', 'beton', 'বেতন', 'bonus', 'tuition fee', 'income'],
  'transport': [
    'rickshaw', 'riksha', 'রিকশা', 'bus', 'বাস', 'cng', 'সিএনজি',
    'uber', 'pathao', 'train', 'ট্রেন', 'launch', 'ভাড়া',
    'vara', 'bhara', 'fare', 'auto', 'মিশুক', 'tempo', 'gari', 'গাড়ি',
    'car fare', 'fuel', 'petrol', 'octane', 'bada', 'ভাড়া',
    // Regional/dialectal spellings of fare/vehicle words.
    'bara', 'bada', 'bhada',
  ],
  'food': [
    'khawa', 'khabar', 'খাওয়া', 'খাবার', 'cha', 'চা', 'tea', 'coffee',
    // Regional/dialectal: khaon/khaici/khaisi (ate), khailam.
    'khaon', 'khaici', 'khaisi', 'khailam',
    'biryani', 'বিরিয়ানি', 'burger', 'pizza', 'hotel', 'restaurant',
    'nasta', 'নাস্তা', 'breakfast', 'lunch', 'dinner', 'meal', 'snacks',
    'fuchka', 'ফুচকা', 'singara', 'সিঙ্গারা', 'puri', 'পুরি', 'samosa', 'juice',
    'cake', 'misti',
  ],
  'groceries': [
    'bazar',
    'বাজার',
    'groceries',
    'grocery',
    'chal',
    'চাল',
    'dim',
    'ডিম',
    'mach',
    'মাছ',
    'murgi',
    'মুরগি',
    'shobji',
    'সবজি',
    'tel',
    'তেল',
    'alu',
    'peyaj',
    'dudh',
    'milk',
  ],
  'home': [
    'basha',
    'বাসা',
    'rent',
    'current bill',
    'বিদ্যুৎ',
    'gas bill',
    'pani bill',
    'mess',
    'মেস',
    'khala',
    'খালা',
    'electricity',
    'water bill',
  ],
  'mobile': [
    'recharge',
    'রিচার্জ',
    'flexiload',
    'mb',
    'internet',
    'wifi',
    'wi-fi',
    'mobile',
    'মোবাইল',
    'sim',
    'data pack',
    'minutes',
  ],
  'study': [
    'boi',
    'বই',
    'khata',
    'খাতা',
    'class',
    'ক্লাস',
    'exam',
    'পরীক্ষা',
    'fee',
    'ফি',
    'photocopy',
    'print',
    'college',
    'কলেজ',
    'tuition',
    'book',
    'notebook',
    'pen',
  ],
  'health': [
    'oshudh',
    'ওষুধ',
    'doctor',
    'ডাক্তার',
    'pharmacy',
    'ফার্মেসি',
    'medicine',
    'hospital',
    'হাসপাতাল',
    'treatment',
  ],
  'gaming': [
    'game',
    'গেম',
    'blood strike',
    'diamond',
    'topup',
    'top up',
    'top-up',
    'pubg',
    'free fire',
    'steam',
    'gaming',
  ],
  'hangout': [
    'adda',
    'আড্ডা',
    'bondhu',
    'বন্ধু',
    'cinema',
    'movie',
    'সিনেমা',
    'ghura',
    'ঘোরা',
    'trip',
    'hangout',
  ],
  'smoking': [
    'cigarette',
    'cigarettes',
    'sigaret',
    'সিগারেট',
    'biri',
    'বিড়ি',
    'smoke',
  ],
  'shopping': [
    'shopping',
    'kinakata',
    'কেনাকাটা',
    'shirt',
    'শার্ট',
    'pant',
    'pants',
    't-shirt',
    'tshirt',
    'jama',
    'জামা',
    'juta',
    'জুতা',
    'shoes',
    'shoe',
    'sneaker',
    'clothes',
    'dress',
    'watch',
    'ghori',
    'bag',
    'sunglass',
    'perfume',
    'bike',
    'বাইক',
    'motorcycle',
    'মোটরসাইকেল',
  ],
  'gift': [
    'gift',
    'upohar',
    'উপহার',
    'dise',
    'dilo',
    'diyeche',
    'abbu',
    'ammu'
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
    'na na na',
    'na na',
    'na ashole',
    'ashole',
    'no no no',
    'no no',
    'actually',
    'sorry',
    'wait wait',
    'mane na',
    'bhul hoise',
    'bhul',
    'thik kore',
    'না না না',
    'না না',
    'আসলে',
    'ভুল',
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
    // "bKash e 500 pathailam na ashole 400": correction is only a
    // new amount — keep the original context, swap the amount.
    if (RegExp(r'^[০-৯0-9][০-৯0-9,]*\s*(taka|tk|টাকা)?$').hasMatch(rest)) {
      final before = text.substring(0, cut).trim();
      final swapped = before.replaceFirst(
          RegExp(r'[০-৯0-9][০-৯0-9,]*'), rest.split(RegExp(r'\s+')).first);
      if (swapped != before) return swapped;
    }
    if (rest.length >= 2) return rest;
  }
  return text;
}

double? extractAmount(String text) {
  // Date numbers are not money: "3 tarikh e 200 taka cha" is 200,
  // not 3. Strip every date phrase (tarikh, month names, ISO,
  // "2 din age", quantities) before looking for an amount.
  final cleaned = _stripDatePhrases(text);
  final normalized = normalizeDigits(cleaned).replaceAll(',', '');
  final digitMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(normalized);
  if (digitMatch != null) {
    var value = double.parse(digitMatch.group(1)!);
    final after = normalized.substring(digitMatch.end).trimLeft();
    // Bangla scale words multiply, they are not the amount:
    // ১ লক্ষ = 100000, ২ হাজার = 2000, ১ কোটি = 10000000.
    if (after.startsWith('কোটি') ||
        after.startsWith('crore') ||
        after.startsWith('koti')) {
      value *= 10000000;
    } else if (after.startsWith('লক্ষ') ||
        after.startsWith('লাখ') ||
        after.startsWith('lakh') ||
        after.startsWith('lac') ||
        after.startsWith('lokkho')) {
      value *= 100000;
    } else if (after.startsWith('hajar') ||
        after.startsWith('হাজার') ||
        after.startsWith('thousand') ||
        RegExp(r'^k(?![a-z])').hasMatch(after)) {
      value *= 1000;
    }
    return value;
  }
  final words = cleaned.toLowerCase().split(RegExp(r'\s+'));
  const scales = <String, double>{
    'লক্ষ': 100000,
    'লাখ': 100000,
    'lakh': 100000,
    'lokkho': 100000,
    'কোটি': 10000000,
    'crore': 10000000,
    'koti': 10000000,
    'হাজার': 1000,
    'hajar': 1000,
    'thousand': 1000,
  };
  // Indian/Bangla grouping: "ek hajar eksho egaro" =
  // (1 x 1000) + 100 + 11 = 1111. "arai hajar" = 2500,
  // "der lakh" = 150000, "sare tin hajar" = 3500.
  double total = 0;
  double current = 0;
  var found = false;
  var sare = false;
  for (final w in words) {
    if (w == 'সাড়ে' || w == 'sare' || w == 'saare') {
      sare = true;
      continue;
    }
    final scale = scales[w];
    if (scale != null) {
      var base = current == 0 ? 1.0 : current;
      if (sare) base += 0.5;
      total += base * scale;
      current = 0;
      sare = false;
      found = true;
      continue;
    }
    if (w == 'শো' || w == 'sho' || w == 'শত' || w == 'hundred') {
      current = (current == 0 ? 1 : current) * 100;
      found = true;
      continue;
    }
    final v = _numberWords[w];
    if (v != null) {
      // hajar inside _numberWords is a scale, handled above;
      // eksho/duisho etc. arrive as their full value.
      current += v;
      found = true;
    }
  }
  total += current;
  return found ? total : null;
}

String extractCategoryId(String text) {
  final lower = text.toLowerCase();
  for (final entry in _categoryKeywords.entries) {
    for (final kw in entry.value) {
      // ASCII keywords must match as whole words, so "cha" does
      // not fire inside "charge" and "tea" not inside "steam".
      // Bangla keywords have no word boundaries to lean on.
      final isAscii = kw.codeUnits.every((c) => c < 128);
      if (isAscii) {
        final pattern =
            RegExp(r'(?<![a-z])' + RegExp.escape(kw) + r'(?![a-z])');
        if (pattern.hasMatch(lower)) return entry.key;
      } else if (lower.contains(kw)) {
        return entry.key;
      }
    }
  }
  return 'other';
}

/// Gregorian month names: English, abbreviations, Bangla script
/// and romanised Bangla.
const _monthNames = <String, int>{
  'january': 1,
  'jan': 1,
  'february': 2,
  'feb': 2,
  'march': 3,
  'mar': 3,
  'april': 4,
  'apr': 4,
  'may': 5,
  'june': 6,
  'jun': 6,
  'july': 7,
  'jul': 7,
  'august': 8,
  'aug': 8,
  'september': 9,
  'sept': 9,
  'sep': 9,
  'october': 10,
  'oct': 10,
  'november': 11,
  'nov': 11,
  'december': 12,
  'dec': 12,
  'জানুয়ারি': 1,
  'জানুয়ারী': 1,
  'januyari': 1,
  'janwari': 1,
  'ফেব্রুয়ারি': 2,
  'ফেব্রুয়ারী': 2,
  'februyari': 2,
  'মার্চ': 3,
  'এপ্রিল': 4,
  'মে': 5,
  'জুন': 6,
  'জুলাই': 7,
  'আগস্ট': 8,
  'সেপ্টেম্বর': 9,
  'অক্টোবর': 10,
  'নভেম্বর': 11,
  'ডিসেম্বর': 12,
  'disembor': 12,
  'decembor': 12,
};

/// Bangla calendar months -> (Gregorian month, day it starts).
/// "5 boishakh" is about 18 April; the year closest to today wins.
const _banglaCalendarMonths = <String, (int, int)>{
  'boishakh': (4, 14),
  'বৈশাখ': (4, 14),
  'joishtho': (5, 15),
  'jyoishtho': (5, 15),
  'জ্যৈষ্ঠ': (5, 15),
  'ashar': (6, 15),
  'আষাঢ়': (6, 15),
  'srabon': (7, 16),
  'shrabon': (7, 16),
  'শ্রাবণ': (7, 16),
  'bhadro': (8, 16),
  'ভাদ্র': (8, 16),
  'ashwin': (9, 16),
  'ashshin': (9, 16),
  'আশ্বিন': (9, 16),
  'kartik': (10, 17),
  'কার্তিক': (10, 17),
  'ogrohayon': (11, 16),
  'agrahayan': (11, 16),
  'অগ্রহায়ণ': (11, 16),
  'poush': (12, 16),
  'পৌষ': (12, 16),
  'magh': (1, 15),
  'মাঘ': (1, 15),
  'falgun': (2, 14),
  'ফাল্গুন': (2, 14),
  'chaitro': (3, 15),
  'choitro': (3, 15),
  'চৈত্র': (3, 15),
};

/// Number words that can name a day ("tin tarikh", "dui din age").
final _dayWords = <String, int>{
  for (final e in _numberWords.entries)
    if (e.value >= 1 && e.value <= 31 && e.value == e.value.roundToDouble())
      e.key: e.value.toInt(),
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
};

String _alternation(Iterable<String> words) {
  final sorted = words.toList()..sort((a, b) => b.length.compareTo(a.length));
  return sorted.map(RegExp.escape).join('|');
}

final _monthPattern = _alternation(_monthNames.keys);
final _banglaMonthPattern = _alternation(_banglaCalendarMonths.keys);
final _dayWordPattern = _alternation(_dayWords.keys);

/// "tarikh" / "তারিখ" with an attached postposition:
/// tarikhe, tarikher, তারিখে, তারিখের.
const _tarikhPattern = r'(?:tarikh|তারিখ)(?:er|e|te|ের|ে|তে)?';

/// A real day of the month, so "cha 50 december e" keeps 50 as
/// the amount instead of reading it as a date.
const _dayDigitPattern = r'(?:[1-9]|[12][0-9]|3[01])';

/// Optional explicit year after a month-day. A year directly
/// followed by taka/tk is money ("5 december 2025 taka cha"),
/// not a year, so it is left for the amount parser.
const _yearPattern = r'(?:\s*,?\s*((?:19|20)\d{2})(?!\s*(?:taka|tk|টাকা)))?';
const _yearStripPattern =
    r'(?:\s*,?\s*(?:(?:19|20)\d{2})(?!\s*(?:taka|tk|টাকা)))?';

/// Removes date phrases (and other non-money numbers: durations,
/// quantities) so amount extraction and title cleanup never
/// mistake "3" in "3 tarikh" for 3 taka. Bangla digits are
/// normalised first, so ৩ তারিখ works too.
String _stripDatePhrases(String text) {
  var out = normalizeDigits(text);
  final patterns = <RegExp>[
    // ISO / numeric: 2026-12-05, 2026/12/5, 05-12-2026
    RegExp(r'(?<![0-9])\d{4}[-/]\d{1,2}[-/]\d{1,2}(?![0-9])'),
    RegExp(r'(?<![0-9])\d{1,2}[-/]\d{1,2}[-/]\d{4}(?![0-9])'),
    // 5 December / 5 tarikh December / pach december 2025
    RegExp(
        '(?<![a-z0-9])(?:$_dayDigitPattern|$_dayWordPattern)(?:st|nd|rd|th)?'
        '\\s+(?:$_tarikhPattern\\s+)?'
        '(?:$_monthPattern|$_banglaMonthPattern)(?:ের|তে|ে)?'
        '$_yearStripPattern'
        '(?![a-z0-9])',
        caseSensitive: false),
    // December 5 / December er 5 tarikh / ডিসেম্বরের ৫ তারিখ
    RegExp(
        '(?<![a-z0-9])(?:$_monthPattern|$_banglaMonthPattern)'
        '(?:ের|তে|ে)?\\s+(?:er\\s+|এর\\s+)?'
        '(?:$_dayDigitPattern|$_dayWordPattern)(?:st|nd|rd|th)?'
        '(?:\\s*$_tarikhPattern)?'
        '$_yearStripPattern'
        '(?![a-z0-9])',
        caseSensitive: false),
    // 3 tarikh / ৩ তারিখে / tin tarikh / tarikh 3
    RegExp(
        '(?<![a-z0-9])(?:$_dayDigitPattern|$_dayWordPattern)(?:st|nd|rd|th)?'
        '\\s*$_tarikhPattern(?![a-z])',
        caseSensitive: false),
    RegExp(
        '(?<![a-z0-9])$_tarikhPattern\\s*'
        '(?:$_dayDigitPattern|$_dayWordPattern)(?:st|nd|rd|th)?(?![a-z0-9])',
        caseSensitive: false),
    // Bare ordinal: 3rd / 5th (day of this month)
    RegExp('(?<![a-z0-9])$_dayDigitPattern(?:st|nd|rd|th)(?![a-z])',
        caseSensitive: false),
    // 2 din age / dui soptaho age / 3 days ago / 2 din pore
    RegExp(
        '(?<![a-z0-9])(?:\\d+|$_dayWordPattern)\\s*'
        '(?:din|দিন|days?|soptaho|সপ্তাহ|weeks?|mash|মাস|months?)\\s*'
        '(?:age|ago|আগে|por|pore|পরে|later)(?![a-z])',
        caseSensitive: false),
    // last week / goto soptaho / agami mash / soptaho age
    RegExp(
        r'(?<![a-z])(?:last|goto|গত|agami|আগামী|next)\s+'
        r'(?:week|soptaho|সপ্তাহ|mash|মাস|month)(?![a-z])',
        caseSensitive: false),
    RegExp(
        r'(?<![a-z0-9])(?:soptaho|সপ্তাহ|week|mash|মাস|month)\s*'
        r'(?:age|ago|আগে)(?![a-z])',
        caseSensitive: false),
    // Relative day words, longest first so gotokal/agamikal are
    // consumed whole, never as kalke/kal.
    RegExp(r'(?<![a-z])(?:goto|গত)\s+(?:porshu|পরশু(?:দিন)?)(?![a-z])',
        caseSensitive: false),
    RegExp(
        r'(?<![a-z0-9])(?:day after tomorrow|day before yesterday|'
        r'gotokal|গতকাল|yesterday|agamikal|আগামীকাল|kalke|কালকে|'
        r'tomorrow|porshu|পরশু(?:দিন)?|ajke|আজকে|today|aaj|আজ|kal|কাল)'
        r'(?![a-z])',
        caseSensitive: false),
    // Durations and quantities are not money either:
    // "hotel 2 din 3000", "2 ta cigarette 40 taka".
    RegExp(
        r'(?<![a-z0-9])\d+\s*(?:din|দিন|days?|soptaho|সপ্তাহ|weeks?|'
        r'mash|মাস|months?)(?![a-z])',
        caseSensitive: false),
    RegExp(
        '(?<![a-z0-9])(?:\\d+\\s*|(?:$_dayWordPattern)\\s+)'
        // Not টা inside টাকা: a Bangla letter may not follow.
        '(?:ta|টি|টা)(?![a-zঀ-৿])',
        caseSensitive: false),
  ];
  for (final pattern in patterns) {
    out = out.replaceAll(pattern, ' ');
  }
  return out;
}

/// The date an utterance refers to. [now] is injectable for tests.
/// Handles ajke/today, gotokal/yesterday (-1), kalke/agamikal/
/// tomorrow (+1), porshu (+2; goto porshu = -2), "3 tarikh" /
/// "৩ তারিখ" / "3rd" / "tarikh 3" (that day this month, past or
/// future), "5 December" / "December 5" / "5 dec" and Bangla
/// month names, "2 din age", "last week"/"goto soptaho" (-7)
/// and ISO dates. Default today.
DateTime extractDate(String text, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final lower = normalizeDigits(text).toLowerCase();

  DateTime clampDay(int year, int month, int day) {
    final last = DateTime(year, month + 1, 0).day;
    final d = day < 1 ? 1 : (day > last ? last : day);
    return DateTime(year, month, d);
  }

  int? dayValue(String s) => int.tryParse(s) ?? _dayWords[s];

  DateTime? resolveMonth(String name, int day, int? year) {
    final month = _monthNames[name];
    if (month != null) return clampDay(year ?? today.year, month, day);
    final bangla = _banglaCalendarMonths[name];
    if (bangla != null) {
      DateTime inYear(int y) =>
          DateTime(y, bangla.$1, bangla.$2).add(Duration(days: day - 1));
      if (year != null) return inYear(year);
      var best = inYear(today.year);
      for (final y in [today.year - 1, today.year + 1]) {
        final candidate = inYear(y);
        if (candidate.difference(today).inDays.abs() <
            best.difference(today).inDays.abs()) {
          best = candidate;
        }
      }
      return best;
    }
    return null;
  }

  // ISO: 2026-12-05 (also 2026/12/5), then 05-12-2026.
  var match = RegExp(r'(?<![0-9])(\d{4})[-/](\d{1,2})[-/](\d{1,2})(?![0-9])')
      .firstMatch(lower);
  if (match != null) {
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    if (m >= 1 && m <= 12 && d >= 1 && d <= 31) return clampDay(y, m, d);
  }
  match = RegExp(r'(?<![0-9])(\d{1,2})[-/](\d{1,2})[-/](\d{4})(?![0-9])')
      .firstMatch(lower);
  if (match != null) {
    final d = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final y = int.parse(match.group(3)!);
    if (m >= 1 && m <= 12 && d >= 1 && d <= 31) return clampDay(y, m, d);
  }

  // Day + month: "5 December", "pach december", "৫ ডিসেম্বর".
  match =
      RegExp('(?<![a-z0-9])($_dayDigitPattern|$_dayWordPattern)(?:st|nd|rd|th)?'
              '\\s+(?:$_tarikhPattern\\s+)?'
              '($_monthPattern|$_banglaMonthPattern)(?:ের|তে|ে)?'
              '$_yearPattern(?![a-z0-9])')
          .firstMatch(lower);
  if (match != null) {
    final day = dayValue(match.group(1)!);
    final year = match.group(3) == null ? null : int.tryParse(match.group(3)!);
    if (day != null && day >= 1 && day <= 31) {
      final resolved = resolveMonth(match.group(2)!, day, year);
      if (resolved != null) return resolved;
    }
  }

  // Month + day: "December 5", "December er 5 tarikh".
  match = RegExp('(?<![a-z0-9])($_monthPattern|$_banglaMonthPattern)'
          '(?:ের|তে|ে)?\\s+(?:er\\s+|এর\\s+)?'
          '($_dayDigitPattern|$_dayWordPattern)(?:st|nd|rd|th)?'
          '(?:\\s*$_tarikhPattern)?$_yearPattern(?![a-z0-9])')
      .firstMatch(lower);
  if (match != null) {
    final day = dayValue(match.group(2)!);
    final year = match.group(3) == null ? null : int.tryParse(match.group(3)!);
    if (day != null && day >= 1 && day <= 31) {
      final resolved = resolveMonth(match.group(1)!, day, year);
      if (resolved != null) return resolved;
    }
  }

  // Tarikh / bare ordinal: that day this month, past or future.
  for (final pattern in [
    RegExp('(?<![a-z0-9])($_dayDigitPattern|$_dayWordPattern)(?:st|nd|rd|th)?'
        '\\s*$_tarikhPattern(?![a-z])'),
    RegExp('(?<![a-z0-9])$_tarikhPattern\\s*'
        '($_dayDigitPattern|$_dayWordPattern)(?:st|nd|rd|th)?(?![a-z0-9])'),
    RegExp('(?<![a-z0-9])($_dayDigitPattern)(?:st|nd|rd|th)(?![a-z])'),
  ]) {
    match = pattern.firstMatch(lower);
    if (match != null) {
      final day = dayValue(match.group(1)!);
      if (day != null && day >= 1 && day <= 31) {
        return clampDay(today.year, today.month, day);
      }
    }
  }

  bool hasWord(String w) =>
      RegExp('(?<![a-z])${RegExp.escape(w)}(?![a-z])').hasMatch(lower);
  bool hasAny(List<String> words) => words.any((w) =>
      w.codeUnits.every((c) => c < 128) ? hasWord(w) : lower.contains(w));

  // Porshu is the day after tomorrow; only "goto porshu" is past.
  if (RegExp(r'(?:goto|গত)\s+(?:porshu|পরশু)').hasMatch(lower) ||
      hasWord('day before yesterday')) {
    return today.subtract(const Duration(days: 2));
  }
  if (hasAny(['porshu', 'পরশু', 'day after tomorrow'])) {
    return today.add(const Duration(days: 2));
  }
  if (hasAny(['gotokal', 'গতকাল', 'yesterday'])) {
    return today.subtract(const Duration(days: 1));
  }
  if (hasAny(
      ['kalke', 'agamikal', 'কালকে', 'আগামীকাল', 'tomorrow', 'kal', 'কাল'])) {
    return today.add(const Duration(days: 1));
  }
  if (hasAny(['ajke', 'aaj', 'আজকে', 'আজ', 'today'])) return today;

  // "2 din age", "dui soptaho age", "3 days ago", "2 din pore".
  match = RegExp('(?<![a-z0-9])(\\d+|$_dayWordPattern)\\s*'
          '(din|দিন|days?|soptaho|সপ্তাহ|weeks?|mash|মাস|months?)\\s*'
          '(age|ago|আগে|por|pore|পরে|later)(?![a-z])')
      .firstMatch(lower);
  if (match != null) {
    final n = dayValue(match.group(1)!) ?? 0;
    final unit = match.group(2)!;
    final dir = match.group(3)!;
    final future =
        dir == 'por' || dir == 'pore' || dir == 'পরে' || dir == 'later';
    final sign = future ? 1 : -1;
    if (unit == 'mash' || unit == 'মাস' || unit.startsWith('month')) {
      return clampDay(today.year, today.month + sign * n, today.day);
    }
    final per =
        (unit == 'soptaho' || unit == 'সপ্তাহ' || unit.startsWith('week'))
            ? 7
            : 1;
    return today.add(Duration(days: sign * n * per));
  }

  // "last week" / "goto soptaho" / "soptaho age" = a week ago.
  if (RegExp(r'(?:last|goto|গত)\s+(?:week|soptaho|সপ্তাহ)').hasMatch(lower) ||
      RegExp(r'(?:soptaho|সপ্তাহ|week)\s*(?:age|ago|আগে)').hasMatch(lower)) {
    return today.subtract(const Duration(days: 7));
  }
  if (RegExp(r'(?:agami|আগামী|next)\s+(?:week|soptaho|সপ্তাহ)')
      .hasMatch(lower)) {
    return today.add(const Duration(days: 7));
  }
  if (RegExp(r'(?:last|goto|গত)\s+(?:mash|মাস|month)').hasMatch(lower) ||
      RegExp(r'(?:mash|মাস|month)\s*(?:age|ago|আগে)').hasMatch(lower)) {
    return clampDay(today.year, today.month - 1, today.day);
  }
  if (RegExp(r'(?:agami|আগামী|next)\s+(?:mash|মাস|month)').hasMatch(lower)) {
    return clampDay(today.year, today.month + 1, today.day);
  }
  return today;
}

/// Words that carry no title meaning: pronouns, date/time words,
/// money verbs and Banglish postpositions. Stripped so a messy
/// utterance becomes an organized title, not a transcript.
final _noteFiller = <String>{
  // pronouns / particles
  'ami', 'amar', 'amake', 'tumi', 'se', 'eta', 'oita', 'eita', 'oi',
  'ei', 'je', 'na', 'ni', 'ki', 'ke', 'er', 'te', 'e', 'theke',
  'diye', 'jonno', 'kache', 'kach', 'sathe', 'shathe', 'kore', 'kori',
  'korlam', 'korchi', 'korsi', 'holo', 'hoise', 'hoyeche', 'hoye',
  'gelo', 'gese', 'gechi', 'gelam', 'giyechi', 'giye', 'pore',
  'tarpor', 'erpor', 'then', 'lagse', 'laglo', 'lagbe', 'ache', 'chilo', 'ekta',
  'ekti', 'ta', 'ti', 'gula', 'gulo', 'kichu', 'ektu', 'onek', 'just',
  'please', 'hmm', 'accha', 'acha', 'oh', 'are', 'mane', 'i', 'my',
  'me', 'the', 'a', 'an', 'this', 'that', 'it', 'was', 'is',
  // money verbs / nouns
  'taka', 'tk', 'টাকা', 'khoroch', 'খরচ', 'kinlam', 'kinsi', 'kinchi',
  'kena', 'kine', 'kinte', 'dilam', 'disi', 'diyechi', 'nilam', 'nisi',
  'khaisi', 'kheyechi', 'kheye', 'khawa', 'খাওয়া', 'dhar', 'ধার',
  'spent', 'spend', 'paid', 'pay', 'bought', 'buy', 'cost', 'costs',
  'add', 'koro', 'korun', 'dao', 'rakho', 'likho',
  // dates / times (month names spread in below)
  'ajke', 'aaj', 'aj', 'gotokal', 'kalke', 'agamikal', 'kal', 'porshu',
  'today', 'yesterday', 'tomorrow', 'tarikh', 'তারিখ', 'goto', 'গত',
  'agami', 'আগামী', 'soptaho', 'সপ্তাহ', 'week', 'weeks', 'mash', 'মাস',
  'month', 'months', 'por', 'পরে', 'আগে', 'দিন', 'day', 'days',
  'পরশু', 'পরশুদিন', 'আগামীকাল', 'কাল', 'তে', 'ের',
  'sokale', 'sokal', 'dupure', 'dupur',
  'bikele', 'bikel', 'rate', 'raat', 'din', 'age', 'ago', 'last',
  'আজকে', 'আজ', 'গতকাল', 'কালকে', 'সকালে', 'দুপুরে', 'বিকেলে', 'রাতে',
  'কিনতে', 'কিনলাম', 'কিনছি', 'লাগছে', 'লেগেছে', 'প্রায়', 'প্রায়', 'আমার',
  'হইছে', 'হয়েছে', 'গেছে', 'দিছি', 'নিছি', 'খাইছি', 'জন্য', 'থেকে',
  // number words (amounts typed in words, not digits)
  'der', 'arai', 'hajar', 'হাজার', 'thousand', 'sho', 'শো',
  'লক্ষ', 'লাখ', 'কোটি', 'lakh', 'lokkho', 'crore', 'koti', 'lac',
  ..._monthNames.keys,
  ..._banglaCalendarMonths.keys,
};

/// Banglish/Bangla item words -> the tidy English title word.
/// Proper nouns are deliberately absent: they pass through as-is.
const _noteWords = <String, String>{
  'cha': 'Tea',
  'চা': 'Tea',
  'cigarette': 'Cigarette',
  'cigarettes': 'Cigarette',
  'sigaret': 'Cigarette',
  'সিগারেট': 'Cigarette',
  'biri': 'Biri',
  'বিড়ি': 'Biri',
  'rickshaw': 'Rickshaw',
  'riksha': 'Rickshaw',
  'রিকশা': 'Rickshaw',
  'bus': 'Bus',
  'বাস': 'Bus',
  'cng': 'CNG',
  'সিএনজি': 'CNG',
  'gari': 'Car',
  'গাড়ি': 'Car',
  'bhara': 'fare',
  'vara': 'fare',
  'ভাড়া': 'fare',
  'bazar': 'Groceries',
  'বাজার': 'Groceries',
  'oshudh': 'Medicine',
  'ওষুধ': 'Medicine',
  'boi': 'Book',
  'বই': 'Book',
  'khata': 'Notebook',
  'খাতা': 'Notebook',
  'nasta': 'Breakfast',
  'নাস্তা': 'Breakfast',
  'khabar': 'Meal',
  'খাবার': 'Meal',
  'basha': 'Home',
  'বাসা': 'Home',
  'khala': 'Khala',
  'খালা': 'Khala',
  'mess': 'Mess',
  'মেস': 'Mess',
  'recharge': 'Recharge',
  'রিচার্জ': 'Recharge',
  'wifi': 'Wi-Fi',
  'sim': 'SIM',
  'mb': 'MB',
  'clg': 'College',
  'college': 'College',
  'singara': 'Singara',
  'puri': 'Puri',
  'shirt': 'Shirt',
  'pant': 'Pant',
  'bkash': 'bKash',
  'nagad': 'Nagad',
  'pathao': 'Pathao',
  'uber': 'Uber',
  'pubg': 'PUBG',
  'topup': 'Top-up',
  'top-up': 'Top-up',
  'adda': 'Adda',
  'আড্ডা': 'Adda',
  'bondhu': 'Friends',
  'বন্ধু': 'Friends',
  'upohar': 'Gift',
  'উপহার': 'Gift',
  'jama': 'Clothes',
  'জামা': 'Clothes',
  'juta': 'Shoes',
  'জুতা': 'Shoes',
  'dim': 'Eggs',
  'ডিম': 'Eggs',
  'mach': 'Fish',
  'মাছ': 'Fish',
  'murgi': 'Chicken',
  'মুরগি': 'Chicken',
  'chal': 'Rice',
  'চাল': 'Rice',
  'dudh': 'Milk',
  'misti': 'Sweets',
  'ar': '&',
  'and': '&',
  'বাইক': 'Bike',
  'মোটরসাইকেল': 'Motorcycle',
  'মোবাইল': 'Mobile',
  'ফোন': 'Phone',
  'ল্যাপটপ': 'Laptop',
  'কম্পিউটার': 'Computer',
  'বিল': 'Bill',
  'কফি': 'Coffee',
};

const _smallWords = {'for', 'with', 'of', 'to', 'from', 'in', 'on', '&'};

/// Transport on its own almost always means the fare.
const _fareWords = {'Rickshaw', 'Bus', 'CNG', 'Car'};

/// Turns messy speech into an organized title:
/// "ajke sokale 2 ta cigarette khaisi 40 taka" -> "Cigarette"
/// "rickshaw bhara 120" -> "Rickshaw fare"
/// "cha ar singara 80"  -> "Tea & Singara"
/// Proper nouns survive; filler, amounts and date words do not.
String cleanNote(String text) {
  final corrected = applyCorrections(text.trim());
  final stripped = normalizeDigits(_stripDatePhrases(corrected))
      // amounts: 120, 1.5k, 500 taka, ৳500, ordinals: 3rd
      .replaceAll(
          RegExp(r'৳?\s*\d+(?:\.\d+)?\s*(?:st|nd|rd|th|k|taka|tk|টাকা)?\b',
              caseSensitive: false),
          ' ')
      .replaceAll(RegExp(r'[.,;:!?()\[\]{}"“”]'), ' ');
  final words = <String>[];
  for (final raw in stripped.split(RegExp(r'\s+'))) {
    final word = raw.trim();
    if (word.isEmpty) continue;
    final lower = word.toLowerCase();
    if (_noteFiller.contains(lower) || _numberWords.containsKey(lower)) {
      continue;
    }
    final mapped = _noteWords[lower] ?? _noteWords[word];
    final titled = mapped ?? _titleWord(word);
    // Drop consecutive duplicates ("cha cha") and stray "&".
    if (words.isNotEmpty && words.last == titled) continue;
    if (titled == '&' && (words.isEmpty || words.last == '&')) continue;
    words.add(titled);
  }
  while (words.isNotEmpty && words.last == '&') {
    words.removeLast();
  }
  if (words.isEmpty) return 'Expense';
  // "Rickshaw" alone -> "Rickshaw fare"; never double the fare.
  if (words.length == 1 && _fareWords.contains(words.single)) {
    words.add('fare');
  }
  // A title, not a sentence.
  final kept = words.length > 4 ? words.sublist(0, 4) : words;
  while (kept.isNotEmpty && kept.last == '&') {
    kept.removeLast();
  }
  if (kept.isEmpty) return 'Expense';
  return [
    for (var i = 0; i < kept.length; i++)
      if (i > 0 && _smallWords.contains(kept[i].toLowerCase()))
        kept[i].toLowerCase()
      else if (i == 0 && kept[i].length > 1 && kept[i] == kept[i].toLowerCase())
        kept[i][0].toUpperCase() + kept[i].substring(1)
      else
        kept[i],
  ].join(' ');
}

String _titleWord(String word) {
  // Keep words that already carry casing (bKash, Wi-Fi, iPhone,
  // a name typed with capitals) exactly as they are.
  final hasInnerCapital =
      word.length > 1 && word.substring(1).contains(RegExp(r'[A-Z]'));
  if (hasInnerCapital) return word;
  final lower = word.toLowerCase();
  if (_smallWords.contains(lower)) return lower;
  // Hyphenated words title-case each part: top-up -> Top-Up is
  // handled by the map; cash-out -> Cash-Out.
  return lower
      .split('-')
      .map((part) =>
          part.isEmpty ? part : part[0].toUpperCase() + part.substring(1))
      .join('-');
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
    'ami',
    'ajke',
    'aaj',
    'taka',
    'tk',
    'dhar',
    'dilam',
    'nilam',
    'ke',
    'er',
    'kach',
    'kache',
    'theke',
    'amar',
    'pabe',
    'pai',
    'i',
    'owe',
    'lent',
    'borrowed',
    'from',
    'to',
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
/// Regional/dialectal Bangla (ancholik) -> standard forms the
/// parser already understands ("teka", "khaisi", "koilam");
/// normalise before parsing so a regional typer is never dropped.
const _dialectWords = <String, String>{
  'teka': 'taka',
  'tyaka': 'taka',
  'tika': 'taka',
  'khaisi': 'khawa',
  'khaici': 'khawa',
  'khailam': 'khawa',
  'khaon': 'khawa',
  'khaichi': 'khawa',
  'geci': 'gelam',
  'jaisi': 'gelam',
  'korci': 'korlam',
  'koilam': 'korlam',
  'koirsi': 'korlam',
  'disi': 'dilam',
  'dichi': 'dilam',
  'nisi': 'nilam',
  'nichi': 'nilam',
  'aisi': 'ailam',
  'aichi': 'ailam',
  'bara': 'bhara',
  'bada': 'bhara',
  'bhada': 'bhara',
  'bazaar': 'bazar',
  'bajare': 'bazar',
};

String normalizeDialect(String text) {
  var out = text;
  for (final entry in _dialectWords.entries) {
    out = out.replaceAllMapped(
      RegExp('\\b${RegExp.escape(entry.key)}\\b', caseSensitive: false),
      (_) => entry.value,
    );
  }
  return out;
}

/// Which Bangladesh wallet the text names, if any:
/// "bkash e 500 pathailam", "nagad theke cash out".
String extractWallet(String text) {
  final t = text.toLowerCase();
  const map = <String, String>{
    'bkash': 'bKash',
    'bikash': 'bKash',
    'বিকাশ': 'bKash',
    'nagad': 'Nagad',
    'নগদ': 'Nagad',
    'rocket': 'Rocket',
    'রকেট': 'Rocket',
    'upay': 'Upay',
    'উপায়': 'Upay',
    'cellfin': 'CellFin',
    'mcash': 'mCash',
    'ok wallet': 'OK Wallet',
    'surecash': 'SureCash',
    'tap': 'Tap',
    'bank': 'Bank',
    'ব্যাংক': 'Bank',
    'card': 'Card',
    'কার্ড': 'Card',
    'cash': 'Cash',
  };
  for (final e in map.entries) {
    if (t.contains(e.key)) return e.value;
  }
  return 'Cash';
}

bool looksLikeIncome(String text) {
  final t = text.toLowerCase();
  return RegExp(
          r'\b(income|salary|bonus|earned|received|pelam|peyechi|peye|paisi|beton|dise|dilo|diyeche|diyechen|gift|tuition fee|payment pelam|taka dise|taka dilo)\b')
      .hasMatch(t);
}

List<ParsedEntry> parseLocallyAll(String text) {
  final corrected = applyCorrections(normalizeDialect(text.trim()));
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

  // Split a long story into separate expenses. Sequence words
  // ("pore", "tarpor", "then") and joiners ("ar", "and", commas)
  // mark the seams; only segments carrying an amount become
  // entries, so "cha ar singara 80 taka" stays ONE entry while
  // "599 taka shirt kine pore clg e gechi 20 tk vara diye tarpor
  // singara puri khaisi 40 tk" becomes Shirt 599 / College fare
  // 20 / Singara Puri 40.
  final segments = <String>[];
  for (final part in corrected.split(RegExp(
      r'\s+(?:ar|and|plus|\+|pore|tarpor|tar pore|erpor|then|after that)\s+|;\s*|,\s+(?!(?:19|20)\d{2}(?![0-9]))',
      caseSensitive: false))) {
    segments.addAll(_splitByAmounts(part));
  }
  final entries = <ParsedEntry>[];
  if (segments.length > 1) {
    for (final part in segments) {
      final amount = extractAmount(part);
      if (amount != null && amount > 0) {
        entries.add(ParsedEntry(
          kind: EntryKind.expense,
          amount: amount,
          categoryId: extractCategoryId(part),
          note: cleanNote(part),
          date: extractDate(corrected),
          isIncome: looksLikeIncome(part),
          wallet: extractWallet(part),
          confidence: extractCategoryId(part) == 'other' ? 0.55 : 0.9,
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
      isIncome: looksLikeIncome(corrected),
      wallet: extractWallet(corrected),
      isTransfer: _isTransfer(corrected),
      counterWallet: _counterWallet(corrected),
      confidence: extractCategoryId(corrected) == 'other' ? 0.55 : 0.9,
    ),
  ];
}

/// When one segment still holds several digit amounts with no
/// connector between them ("shirt 599 vara 20 singara 40"), cut
/// between the amount tokens so each amount keeps its nearest
/// words. One amount (or none) passes through untouched.
List<String> _splitByAmounts(String segment) {
  // "3 tarikh e 200 taka cha" holds ONE amount, not two: the
  // tarikh number must not trigger a split.
  segment = _stripDatePhrases(segment);
  final tokens = segment.trim().split(RegExp(r'\s+'));
  final amountAt = <int>[];
  for (var i = 0; i < tokens.length; i++) {
    if (RegExp(r'^\d').hasMatch(normalizeDigits(tokens[i]))) {
      amountAt.add(i);
    }
  }
  if (amountAt.length < 2) return [segment];
  final parts = <String>[];
  var start = 0;
  for (var i = 0; i + 1 < amountAt.length; i++) {
    var cut = (amountAt[i] + amountAt[i + 1]) ~/ 2;
    if (cut <= start) cut = amountAt[i] + 1;
    if (cut > start && cut < tokens.length) {
      parts.add(tokens.sublist(start, cut).join(' '));
      start = cut;
    }
  }
  if (start < tokens.length) {
    parts.add(tokens.sublist(start).join(' '));
  }
  final withAmounts =
      parts.where((part) => extractAmount(part) != null).toList();
  return withAmounts.length > 1 ? withAmounts : [segment];
}

bool _isTransfer(String text) {
  final t = text.toLowerCase();
  return t.contains('cash out') ||
      t.contains('cashout') ||
      t.contains('transfer') ||
      t.contains('theke cash') ||
      t.contains('wallet e patha') ||
      t.contains('নগদে তুল');
}

String? _counterWallet(String text) {
  if (!_isTransfer(text)) return null;
  final from = extractWallet(text);
  return from == 'Cash' ? 'bKash' : 'Cash';
}
