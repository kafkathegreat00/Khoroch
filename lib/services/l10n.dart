// ignore_for_file: type=lint

/// Baksho language (v10.3.3, Salman): English (default) or
/// professional Bangla (script). UI strings are written in
/// English in the pages and translated through `'...'`;
/// the English source is the key, so anything untranslated
/// safely falls back to English. Numbers render in Bangla
/// digits (০-৯) in Bangla mode. The choice persists in Store
/// and remounts Home so every string re-renders.
enum AppLanguage { english, bangla }

class L10n {
  static AppLanguage current = AppLanguage.english;
  static bool get bn => current == AppLanguage.bangla;

  static const _digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  /// 1234 -> ১২৩৪ in Bangla mode, unchanged in English.
  static String digits(String s) {
    if (!bn) return s;
    return s.replaceAllMapped(
        RegExp(r'[0-9]'), (m) => _digits[int.parse(m.group(0)!)]);
  }

  static String t(String en) {
    if (!bn) return en;
    final exact = _bn[en];
    if (exact != null) return digits(exact);
    var s = en;
    for (final (pattern, build) in _patterns) {
      final m = pattern.firstMatch(s);
      if (m != null) {
        s = build(m);
        break;
      }
    }
    // Category / wallet names inside composed strings.
    for (final e in _names.entries) {
      s = s.replaceAll(e.key, e.value);
    }
    return digits(s);
  }

  /// Built-in category + wallet display names. User-created
  /// names pass through untouched.
  static const _names = <String, String>{
    'Transport': 'পরিবহন',
    'Food': 'খাবার',
    'Groceries': 'বাজার',
    'Mobile': 'মোবাইল',
    'Study': 'পড়াশোনা',
    'Health': 'স্বাস্থ্য',
    'Gaming': 'গেমিং',
    'Hangout': 'আড্ডা',
    'Salary': 'বেতন',
    'Gift': 'উপহার',
    'Other': 'অন্যান্য',
    'Cash': 'নগদ',
    'Bank': 'ব্যাংক',
    'Card': 'কার্ড',
  };

  static final _patterns = <(RegExp, String Function(Match))>[
    (RegExp(r'^(\d+) entries$'), (m) => '${m[1]}টি এন্ট্রি'),
    (RegExp(r'^Cut (.+)$'), (m) => '${m[1]} কমান'),
    (RegExp(r'^Saves (.+)/month\.$'), (m) => 'মাসে ${m[1]} সাশ্রয় হবে।'),
    (RegExp(r'^Keep it within (.+)\.$'), (m) => '${m[1]}-এর মধ্যে রাখুন।'),
    (RegExp(r'^Save income (.+)$'), (m) => 'আয় সংরক্ষণ করুন ${m[1]}'),
    (RegExp(r'^Save all (.+)$'), (m) => 'সব সংরক্ষণ করুন ${m[1]}'),
    (RegExp(r'^Save (.+)$'), (m) => 'সংরক্ষণ করুন ${m[1]}'),
    (RegExp(r'^Settle (.+)$'), (m) => 'পরিশোধ করুন ${m[1]}'),
    (RegExp(r'^Pay (.+)$'), (m) => '${m[1]}-কে পরিশোধ করুন'),
    (RegExp(r'^Receive from (.+)$'), (m) => '${m[1]}-এর কাছ থেকে গ্রহণ করুন'),
    (RegExp(r'^Edit (.+)$'), (m) => '${m[1]} সম্পাদনা করুন'),
    (RegExp(r'^Nothing in (.+) yet$'), (m) => '${m[1]}-এ এখনো কিছু নেই'),
    (
      RegExp(r'^Type an expense on Home and file it under (.+)\.$'),
      (m) => 'হোমে একটি খরচ লিখুন এবং ${m[1]}-এ রাখুন।'
    ),
    (RegExp(r'^Budget set: (.+)$'), (m) => 'বাজেট নির্ধারণ করা হয়েছে: ${m[1]}'),
    (RegExp(r'^Limit set: (.+)$'), (m) => 'সীমা নির্ধারণ করা হয়েছে: ${m[1]}'),
    (
      RegExp(r'^Remaining after this: (.+)$'),
      (m) => 'এরপর অবশিষ্ট থাকবে: ${m[1]}'
    ),
    (
      RegExp(r'^Enter an amount up to (.+)\.$'),
      (m) => '${m[1]} পর্যন্ত একটি পরিমাণ লিখুন।'
    ),
    (RegExp(r'^(.+) owes you (.+)$'), (m) => '${m[1]}-এর কাছে আপনার পাওনা ${m[2]}'),
    (RegExp(r'^You owe (.+) (.+)$'), (m) => '${m[1]}-এর কাছে আপনার দেনা ${m[2]}'),
    (RegExp(r'^Settled with (.+)$'), (m) => '${m[1]}-এর সঙ্গে হিসাব মিটেছে'),
    (RegExp(r'^Income \+(.+) this month$'), (m) => 'এই মাসে আয় +${m[1]}'),
    (RegExp(r'^(.+) left of budget$'), (m) => 'বাজেটের ${m[1]} বাকি'),
    (RegExp(r'^(.+)/day$'), (m) => '${m[1]}/দিন'),
    (RegExp(r'^(.+) typical$'), (m) => 'সাধারণত ${m[1]}'),
    (RegExp(r'^Biggest: (.+)$'), (m) => 'সবচেয়ে বড়: ${m[1]}'),
    (RegExp(r'^One big expense: (.+)$'), (m) => 'একটি বড় খরচ: ${m[1]}'),
    (RegExp(r'^Repeating: (.+)$'), (m) => 'বারবার হচ্ছে: ${m[1]}'),
    (
      RegExp(r'^(.+) deleted — its expenses moved to Other$'),
      (m) => '${m[1]} মুছে ফেলা হয়েছে — এর খরচ অন্যান্য-তে সরানো হয়েছে'
    ),
    (RegExp(r'^(.+) deleted$'), (m) => '${m[1]} মুছে ফেলা হয়েছে'),
    (
      RegExp(r'^Wrong PIN — (\d+) tries left\.$'),
      (m) => 'ভুল পিন — আর ${m[1]}বার চেষ্টা করা যাবে।'
    ),
    (
      RegExp(r'^Locked for (\d+) seconds — too many wrong tries\.$'),
      (m) => '${m[1]} সেকেন্ডের জন্য লক করা হয়েছে — অনেকবার ভুল চেষ্টা হয়েছে।'
    ),
    (
      RegExp(r'^Over by (.+) — keep the next (\d+) days light and you are back on track\.$'),
      (m) => '${m[1]} বেশি খরচ হয়েছে — আগামী ${m[2]} দিন হালকা রাখুন, তাহলেই আবার ঠিক পথে ফিরবেন।'
    ),
    (
      RegExp(r'^Over by (.+)\. Essentials only for (\d+) days\.$'),
      (m) => '${m[1]} বেশি খরচ হয়েছে। ${m[2]} দিন শুধু প্রয়োজনীয় খরচ করুন।'
    ),
    (
      RegExp(r'^(.+) left, (\d+) days\. Weekly limit (.+)\.$'),
      (m) => '${m[1]} বাকি, ${m[2]} দিন। সাপ্তাহিক সীমা ${m[3]}।'
    ),
    (
      RegExp(r'^Transfer (.+) → (.+) · not counted as spending$'),
      (m) => 'স্থানান্তর ${m[1]} → ${m[2]} · খরচ হিসেবে ধরা হয় না'
    ),
    (
      RegExp(r'^\+(\d+)% vs last month$'),
      (m) => 'গত মাসের তুলনায় +${m[1]}%'
    ),
    (
      RegExp(r'^−(\d+)% vs last month$'),
      (m) => 'গত মাসের তুলনায় −${m[1]}%'
    ),
    (
      RegExp(r'^Move (.+) aside first\. Six months: (.+)\.$'),
      (m) => 'প্রথমে ${m[1]} আলাদা করে রাখুন। ছয় মাসে: ${m[2]}।'
    ),
    (
      RegExp(r'^(\d+) times, about (.+) each\. Cutting it saves (.+)/month\.$'),
      (m) => '${m[1]}বার, প্রতিবার প্রায় ${m[2]}। কমালে মাসে ${m[3]} সাশ্রয় হবে।'
    ),
    (
      RegExp(r'^(.+) — plan big purchases ahead\.$'),
      (m) => '${m[1]} — বড় কেনাকাটা আগেই পরিকল্পনা করুন।'
    ),
    (
      RegExp(r'^Daily average (.+)\. Set a budget on Home for pace\.$'),
      (m) => 'দৈনিক গড় ${m[1]}। গতির হিসাবের জন্য হোমে বাজেট নির্ধারণ করুন।'
    ),
    (
      RegExp(r'^Spent (.+) so far\. Start around (.+)\.$'),
      (m) => 'এ পর্যন্ত ${m[1]} খরচ হয়েছে। প্রায় ${m[2]} দিয়ে শুরু করুন।'
    ),
    (
      RegExp(r'^Right on pace\. (.+) left\.$'),
      (m) => 'ঠিক গতিতেই আছেন। ${m[1]} বাকি।'
    ),
    (
      RegExp(r'^Under pace\. (.+) left, (.+)/day safe\.$'),
      (m) => 'গতির নিচে আছেন। ${m[1]} বাকি, দিনে ${m[2]} নিরাপদ।'
    ),
    (
      RegExp(r'^Spending faster than the month is passing — (.+) left\.$'),
      (m) => 'মাসের চেয়ে দ্রুত খরচ হচ্ছে — ${m[1]} বাকি।'
    ),
    (RegExp(r'^Saved: (.+)$'), (m) => 'সংরক্ষিত: ${m[1]}'),
    (RegExp(r'^(\d+) expenses · (\d+) debts\. Everything lives on this phone\.$'),
        (m) => '${m[1]}টি খরচ · ${m[2]}টি ঋণ। সবকিছু এই ফোনেই থাকে।'),
    (RegExp(r'^(Received|Paid) (.+) · (.+) left with (.+)$'),
        (m) => '${m[1] == 'Received' ? 'গৃহীত' : 'পরিশোধিত'} ${m[2]} · ${m[4]}-এর কাছে ${m[3]} বাকি'),
    (RegExp(r'^(.+) owes you (.+)\. Enter how much you received — full or a part:$'),
        (m) => '${m[1]}-এর কাছে আপনার পাওনা ${m[2]}। কত পেয়েছেন লিখুন — সম্পূর্ণ বা আংশিক:'),
    (RegExp(r'^You owe (.+) (.+)\. Enter how much you paid — full or a part:$'),
        (m) => '${m[1]}-এর কাছে আপনার দেনা ${m[2]}। কত পরিশোধ করেছেন লিখুন — সম্পূর্ণ বা আংশিক:'),
    (RegExp(r'^Works · (.+)$'), (m) => 'কাজ করছে · ${m[1]}'),
    (RegExp(r'^Month (\d+)/(\d+) · (\d+) expenses total$'),
        (m) => 'মাস ${m[1]}/${m[2]} · মোট ${m[3]}টি খরচ'),
  ];

  static const _bn = <String, String>{
    // Navigation / shell
    'Home': 'হোম',
    'Debts': 'ঋণ',
    'Insights': 'বিশ্লেষণ',
    'Categories': 'বিভাগসমূহ',
    'Settings': 'সেটিংস',
    'Calendar': 'ক্যালেন্ডার',
    'Recent': 'সাম্প্রতিক',
    'History': 'ইতিহাস',
    'See all': 'সব দেখুন',
    'Show less': 'কম দেখুন',
    'All': 'সব',
    'NEW': 'নতুন',
    'New feature — tap to dismiss': 'নতুন ফিচার — সরাতে স্পর্শ করুন',
    'Customize profile picture': 'প্রোফাইল ছবি সাজান',
    'Add expense or income manually': 'নিজে খরচ বা আয় যোগ করুন',
    'Open Baksho AI': 'বাকশো এআই খুলুন',
    'Back to AI writing': 'এআই লেখায় ফিরে যান',
    // Home hero
    'LEFT TO SPEND': 'খরচের জন্য বাকি',
    'SPENT THIS MONTH': 'এই মাসে খরচ',
    'Today': 'আজ',
    'Yesterday': 'গতকাল',
    'Tomorrow': 'আগামীকাল',
    'Safe to use': 'নিরাপদে ব্যবহারযোগ্য',
    'AI Suggestions': 'এআই পরামর্শ',
    'Your expenses will show up here': 'আপনার খরচ এখানে দেখা যাবে',
    'Add manually': 'নিজে যোগ করুন',
    'Type below in Bangla — "cha 50, rickshaw 80" — and Baksho organises it.':
        'নিচে বাংলায় লিখুন — "চা ৫০, রিকশা ৮০" — বাকশো সাজিয়ে দেবে।',
    'Nothing is saved until you tap Save. Back returns to your writing.':
        'সংরক্ষণ না করা পর্যন্ত কিছুই সংরক্ষিত হয় না। ফিরে গেলে আপনার লেখা আবার পাবেন।',
    'AI understood — edit, then Save': 'এআই বুঝেছে — সম্পাদনা করে সংরক্ষণ করুন',
    'Check this one — AI is not fully sure':
        'এটি যাচাই করুন — এআই পুরোপুরি নিশ্চিত নয়',
    'Save': 'সংরক্ষণ করুন',
    'Cancel': 'বাতিল করুন',
    'Undo': 'ফিরিয়ে আনুন',
    'Saved ✓': 'সংরক্ষিত ✓',
    'Thinking…': 'ভাবা হচ্ছে…',
    'Understanding…': 'বোঝা হচ্ছে…',
    'AI is not responding right now.': 'এআই এখন সাড়া দিচ্ছে না।',
    'That did not work. Try saying it another way.':
        'কাজটি হয়নি। অন্যভাবে বলে দেখুন।',
    'OK — review before saving': 'ঠিক আছে — সংরক্ষণের আগে দেখে নিন',
    'Type in Bangla… cha 50, rickshaw 80': 'বাংলায় লিখুন… চা ৫০, রিকশা ৮০',
    'Amount (৳)': 'পরিমাণ (৳)',
    'Category': 'বিভাগ',
    'Wallet': 'ওয়ালেট',
    'All wallets': 'সব ওয়ালেট',
    'Expense': 'খরচ',
    'Income': 'আয়',
    'Expenses': 'খরচসমূহ',
    'Title': 'শিরোনাম',
    'Amount': 'পরিমাণ',
    'Date': 'তারিখ',
    'Bookmark': 'বুকমার্ক',
    'Keeps it pinned at the top': 'সবার ওপরে আটকে রাখে',
    'Note (optional)': 'নোট (ঐচ্ছিক)',
    'Type': 'ধরন',
    'Add an expense': 'খরচ যোগ করুন',
    'Add money': 'টাকা যোগ করুন',
    'Edit expense': 'খরচ সম্পাদনা করুন',
    'Edit income': 'আয় সম্পাদনা করুন',
    'Delete expense': 'খরচ মুছুন',
    'Delete income': 'আয় মুছুন',
    'Delete this expense?': 'এই খরচটি মুছে ফেলবেন?',
    'Delete': 'মুছুন',
    'Enter an amount': 'একটি পরিমাণ লিখুন',
    'Enter a valid amount above 0': '০-এর বেশি একটি বৈধ পরিমাণ লিখুন',
    'Name and amount are both required.': 'নাম ও পরিমাণ দুটোই প্রয়োজন।',
    'Edit date': 'তারিখ সম্পাদনা করুন',
    'No entries on this day.': 'এই দিনে কোনো এন্ট্রি নেই।',
    '1 entry': '১টি এন্ট্রি',
    'entries': 'এন্ট্রি',
    // Categories
    '+ New category': '+ নতুন বিভাগ',
    'New category': 'নতুন বিভাগ',
    'Edit category': 'বিভাগ সম্পাদনা করুন',
    'Delete category': 'বিভাগ মুছুন',
    'Name': 'নাম',
    'Icon': 'আইকন',
    'Colour': 'রং',
    'Save category': 'বিভাগ সংরক্ষণ করুন',
    'add category': 'বিভাগ যোগ করুন',
    'create category': 'বিভাগ তৈরি করুন',
    'Transport': 'পরিবহন',
    'Food': 'খাবার',
    'Groceries': 'বাজার',
    'Mobile': 'মোবাইল',
    'Study': 'পড়াশোনা',
    'Health': 'স্বাস্থ্য',
    'Gaming': 'গেমিং',
    'Hangout': 'আড্ডা',
    'Salary': 'বেতন',
    'Gift': 'উপহার',
    'Other': 'অন্যান্য',
    'Cash': 'নগদ',
    'Bank': 'ব্যাংক',
    'Card': 'কার্ড',
    // Debts
    'Add a debt': 'ঋণ যোগ করুন',
    'Add debt': 'ঋণ যোগ করুন',
    'Person': 'ব্যক্তি',
    'They owe me': 'তিনি আমার কাছে ঋণী',
    'I owe them': 'আমি তাঁর কাছে ঋণী',
    'Owed to you': 'আপনার পাওনা',
    'You owe': 'আপনার দেনা',
    'I owe': 'আমার দেনা',
    'PEOPLE OWE YOU, NET': 'মোট পাওনা',
    'YOU OWE, NET': 'মোট দেনা',
    'No open debts': 'কোনো বকেয়া ঋণ নেই',
    'Type "Rahim 500 taka dhar nilo" on Home, or add one here.':
        'হোমে লিখুন "রহিম ৫০০ টাকা ধার নিল", অথবা এখানে যোগ করুন।',
    'Settled': 'পরিশোধিত',
    'Partial settlement': 'আংশিক পরিশোধ',
    'Pay part': 'আংশিক পরিশোধ করুন',
    'Receive part': 'আংশিক গ্রহণ করুন',
    'Pay': 'পরিশোধ করুন',
    'Receive': 'গ্রহণ করুন',
    'Full amount': 'সম্পূর্ণ পরিমাণ',
    'This settles it fully.': 'এতে সম্পূর্ণ পরিশোধ হয়ে যাবে।',
    'Debt': 'ঋণ',
    'Someone': 'কেউ একজন',
    // Insights / suggestions
    'THIS MONTH': 'এই মাস',
    'Daily average': 'দৈনিক গড়',
    'Daily limit': 'দৈনিক সীমা',
    'Last 7 days': 'গত ৭ দিন',
    'Last month': 'গত মাস',
    'Where it went': 'কোথায় খরচ হয়েছে',
    'Bars show this month.': 'বারগুলো এই মাসের হিসাব দেখাচ্ছে।',
    'Nothing to chart yet': 'এখনো চার্টে দেখানোর কিছু নেই',
    'Add a few expenses and your month will draw itself here.':
        'কয়েকটি খরচ যোগ করুন, আপনার মাসের হিসাব এখানে ফুটে উঠবে।',
    'Add some expenses first': 'প্রথমে কিছু খরচ যোগ করুন',
    'Suggestions appear here from your real spending.':
        'আপনার প্রকৃত খরচ থেকে পরামর্শ এখানে আসবে।',
    'Apply as limit': 'সীমা হিসেবে প্রয়োগ করুন',
    'Limit set ✓': 'সীমা নির্ধারণ করা হয়েছে ✓',
    'Ask the AI': 'এআইকে জিজ্ঞাসা করুন',
    'Save 20% of income': 'আয়ের ২০% সাশ্রয় করুন',
    'Set a monthly budget first': 'প্রথমে মাসিক বাজেট নির্ধারণ করুন',
    'No budget set yet': 'এখনো বাজেট নির্ধারণ করা হয়নি',
    'Cook at home or mess food; skip one outside meal.':
        'বাসায় রান্না করুন বা মেসের খাবার খান; বাইরের একটি খাবার বাদ দিন।',
    'Bus over rickshaw; walk short trips.':
        'রিকশার বদলে বাসে যান; ছোট দূরত্ব হেঁটে যান।',
    'List first, one weekly run.': 'আগে তালিকা করুন, সপ্তাহে একবার বাজার করুন।',
    'Bigger recharge pack, data off on Wi-Fi.':
        'বড় রিচার্জ প্যাক নিন, ওয়াই-ফাইয়ে ডেটা বন্ধ রাখুন।',
    'Library / second-hand / PDF over print.':
        'ছাপা বইয়ের বদলে লাইব্রেরি, পুরোনো বই বা পিডিএফ ব্যবহার করুন।',
    'Ask for generic medicine.': 'জেনেরিক ওষুধ চান।',
    'One fixed purchase a month; free events first.':
        'মাসে একটি নির্দিষ্ট কেনাকাটা রাখুন; আগে ফ্রি ইভেন্ট বেছে নিন।',
    'Split costs; fixed monthly hangout limit.':
        'খরচ ভাগ করে নিন; আড্ডার জন্য মাসিক সীমা ঠিক করুন।',
    'Split home costs clearly with roommates.':
        'রুমমেটদের সঙ্গে বাসার খরচ স্পষ্টভাবে ভাগ করুন।',
    'Wait 24 hours before buying.': 'কেনার আগে ২৪ ঘণ্টা অপেক্ষা করুন।',
    'Could not make the PDF — try again':
        'পিডিএফ তৈরি করা যায়নি — আবার চেষ্টা করুন',
    // Settings
    'You': 'আপনি',
    'Profile picture': 'প্রোফাইল ছবি',
    'Change photo': 'ছবি পরিবর্তন করুন',
    'Choose photo': 'ছবি বেছে নিন',
    'Remove': 'সরিয়ে ফেলুন',
    'Removed': 'সরানো হয়েছে',
    'Upload failed — try again': 'আপলোড ব্যর্থ হয়েছে — আবার চেষ্টা করুন',
    'Drag the photo to position it.': 'ছবিটি টেনে সঠিক জায়গায় বসান।',
    'Zoom': 'জুম',
    'Done': 'সম্পন্ন',
    'Name saved': 'নাম সংরক্ষিত হয়েছে',
    'Monthly budget': 'মাসিক বাজেট',
    'Budget (৳)': 'বাজেট (৳)',
    'Budget saved': 'বাজেট সংরক্ষিত হয়েছে',
    'Budget cleared': 'বাজেট মুছে ফেলা হয়েছে',
    'Save budget': 'বাজেট সংরক্ষণ করুন',
    'Press done on the keyboard to save.':
        'সংরক্ষণ করতে কিবোর্ডের সম্পন্ন বোতাম চাপুন।',
    'Appearance': 'চেহারা',
    'Language': 'ভাষা',
    'English': 'English',
    'Bangla': 'বাংলা',
    'System': 'সিস্টেম',
    'Light': 'হালকা',
    'Dark': 'গাঢ়',
    'Baksho AI': 'বাকশো এআই',
    'Groq API key': 'Groq API কী',
    'Get one free at console.groq.com':
        'console.groq.com থেকে বিনামূল্যে একটি নিন',
    'Save key': 'কী সংরক্ষণ করুন',
    'Test key': 'কী পরীক্ষা করুন',
    'Key saved on this phone': 'কী এই ফোনে সংরক্ষিত হয়েছে',
    'Key cleared — offline parser only':
        'কী মুছে ফেলা হয়েছে — শুধু অফলাইন পার্সার চলবে',
    'App lock': 'অ্যাপ লক',
    'Lock again after background': 'ব্যাকগ্রাউন্ডের পর আবার লক করুন',
    'Immediately': 'সঙ্গে সঙ্গে',
    '1 minute': '১ মিনিট',
    '5 minutes': '৫ মিনিট',
    'Change PIN': 'পিন পরিবর্তন করুন',
    'Set PIN': 'পিন নির্ধারণ করুন',
    'Remove PIN': 'পিন সরিয়ে ফেলুন',
    'Set security question': 'নিরাপত্তা প্রশ্ন নির্ধারণ করুন',
    'Change security question': 'নিরাপত্তা প্রশ্ন পরিবর্তন করুন',
    'Your data': 'আপনার তথ্য',
    'Everything lives on this phone.': 'সবকিছু এই ফোনেই থাকে।',
    'Copy CSV export': 'CSV রপ্তানি অনুলিপি করুন',
    'CSV copied — paste it anywhere':
        'CSV অনুলিপি করা হয়েছে — যেকোনো জায়গায় বসান',
    'Replay the intro': 'ভূমিকা আবার দেখুন',
    'Intro will show on next open': 'পরেরবার খুললে ভূমিকা দেখা যাবে',
    'Created by': 'তৈরি করেছেন',
    // PIN / lock
    'Baksho locked': 'বাকশো লক করা আছে',
    'Enter PIN to unlock': 'খুলতে পিন দিন',
    'Forgot PIN?': 'পিন ভুলে গেছেন?',
    'Wrong PIN.': 'ভুল পিন।',
    'Too many wrong tries — wait 30 seconds.':
        'অনেকবার ভুল চেষ্টা হয়েছে — ৩০ সেকেন্ড অপেক্ষা করুন।',
    'Current PIN': 'বর্তমান পিন',
    'New 4-digit PIN': 'নতুন ৪-সংখ্যার পিন',
    'Confirm PIN': 'পিন নিশ্চিত করুন',
    'Save PIN': 'পিন সংরক্ষণ করুন',
    'Save new PIN': 'নতুন পিন সংরক্ষণ করুন',
    'Set a new PIN': 'নতুন পিন নির্ধারণ করুন',
    'Continue': 'চালিয়ে যান',
    'PIN must be 4 digits.': 'পিন অবশ্যই ৪ সংখ্যার হতে হবে।',
    'PINs do not match.': 'পিন দুটি মিলছে না।',
    'Current PIN is wrong.': 'বর্তমান পিন ভুল।',
    'Enter your current PIN to continue.':
        'চালিয়ে যেতে আপনার বর্তমান পিন দিন।',
    'PIN saved — it locks when you open the app.':
        'পিন সংরক্ষিত হয়েছে — অ্যাপ খুললেই এটি লক হবে।',
    'PIN removed — the app will not lock.':
        'পিন সরানো হয়েছে — অ্যাপ আর লক হবে না।',
    'Security question': 'নিরাপত্তা প্রশ্ন',
    'Security question (for forgot PIN)':
        'নিরাপত্তা প্রশ্ন (পিন ভুলে গেলে)',
    'Question': 'প্রশ্ন',
    'Answer': 'উত্তর',
    'Your answer': 'আপনার উত্তর',
    'Only you should know this': 'এটি শুধু আপনারই জানা উচিত',
    'Add a security question and answer.':
        'একটি নিরাপত্তা প্রশ্ন ও উত্তর যোগ করুন।',
    'Security question saved.': 'নিরাপত্তা প্রশ্ন সংরক্ষিত হয়েছে।',
    'Used on the lock screen if you forget your PIN.':
        'পিন ভুলে গেলে লক স্ক্রিনে এটি ব্যবহৃত হবে।',
    'No security question set — set one in Settings after unlocking.':
        'কোনো নিরাপত্তা প্রশ্ন নির্ধারণ করা নেই — খোলার পর সেটিংসে একটি নির্ধারণ করুন।',
    'Check answer': 'উত্তর যাচাই করুন',
    'Wrong answer — check spelling and try again.':
        'ভুল উত্তর — বানান যাচাই করে আবার চেষ্টা করুন।',
    'by Naimur Rahman': 'নাইমুর রহমান',
    // Onboarding / splash
    'Type it like you say it. Know what\'s left.':
        'যেভাবে বলেন, সেভাবেই লিখুন। কত বাকি আছে জানুন।',
    'Skip': 'এড়িয়ে যান',
    'Next': 'পরবর্তী',
    'Start using Baksho': 'বাকশো ব্যবহার শুরু করুন',
    'Baksho · by Naimur Rahman': 'বাকশো · নাইমুর রহমান',
    'Shown in Settings. Change it anytime.':
        'সেটিংসে দেখা যাবে। যেকোনো সময় পরিবর্তন করুন।',
    'Monthly income / limit (৳, optional)':
        'মাসিক আয় / সীমা (৳, ঐচ্ছিক)',
    'Wallets: Cash, bKash, Nagad and more are ready in the app.':
        'ওয়ালেট: নগদ, বিকাশ, নগদসহ আরও অনেক কিছু অ্যাপে প্রস্তুত আছে।',
    'Do it': 'করুন',
    'Do this?': 'এটি করবেন?',
    'Doing it…': 'করা হচ্ছে…',
    'Open': 'খুলুন',
    'Total': 'মোট',
    'Paid': 'পরিশোধিত',
    'Received': 'গৃহীত',
    'Type it in\nBangla.': 'বাংলায়\nলিখুন।',
    'Debts,\nwithout the\ndrama.': 'ঋণ,\nঝামেলা\nছাড়াই।',
    'One number\ntells the\ntruth.': 'একটি সংখ্যাই\nসত্য\nবলে দেয়।',
    'What should\nwe call you?': 'আপনাকে কী\nনামে ডাকব?',
    '"cha 50, rickshaw 80, shirt 599" — messy, mixed, self-corrected. Baksho splits it, titles it, dates it.':
        '"চা ৫০, রিকশা ৮০, শার্ট ৫৯৯" — এলোমেলো, মিশ্র, নিজে শুধরে নেওয়া। বাকশো ভাগ করে, শিরোনাম দেয়, তারিখ বসায়।',
    'Who borrowed, who you owe, settle in one tap. Type "Rahim 500 taka dhar nilo" and it is recorded.':
        'কে ধার নিল, কার কাছে আপনার দেনা — এক স্পর্শেই হিসাব মিটিয়ে ফেলুন। লিখুন "রহিম ৫০০ টাকা ধার নিল", তাহলেই নথিভুক্ত হয়ে যাবে।',
    'Left to spend, safe per day, where it went — no chart wall, just the answer.':
        'কত বাকি আছে, দিনে কত নিরাপদ, কোথায় গেল — চার্টের দেয়াল নয়, শুধু উত্তরটাই।',
    'Type messy Bangla on Home and the AI organises it. Works offline without a key; a free Groq key makes it smarter. The key stays on this phone only.':
        'হোমে এলোমেলো বাংলায় লিখুন, এআই সাজিয়ে দেবে। কী ছাড়াই অফলাইনে কাজ করে; বিনামূল্যের Groq কী থাকলে আরও বুদ্ধিমান হয়। কী শুধু এই ফোনেই থাকে।',
    'PIN is on. It locks when you open the app, and again after the app stays in the background for the time below. While you are using the app, it stays unlocked.':
        'পিন চালু আছে। অ্যাপ খুললেই লক হবে, এবং নিচের সময় পর্যন্ত ব্যাকগ্রাউন্ডে থাকলেও আবার লক হবে। অ্যাপ ব্যবহারের সময় এটি খোলাই থাকবে।',
    'Set a 4-digit PIN. It will lock when you open the app, and again after the app stays in the background for the time below.':
        'একটি ৪-সংখ্যার পিন নির্ধারণ করুন। অ্যাপ খুললেই লক হবে, এবং নিচের সময় পর্যন্ত ব্যাকগ্রাউন্ডে থাকলেও আবার লক হবে।',
    'Tap a category to see its expenses. Bars show this month.':
        'খরচ দেখতে একটি বিভাগে স্পর্শ করুন। বারগুলো এই মাসের হিসাব দেখাচ্ছে।',
    // Months / weekdays
    'January': 'জানুয়ারি',
    'February': 'ফেব্রুয়ারি',
    'March': 'মার্চ',
    'April': 'এপ্রিল',
    'May': 'মে',
    'June': 'জুন',
    'July': 'জুলাই',
    'August': 'আগস্ট',
    'September': 'সেপ্টেম্বর',
    'October': 'অক্টোবর',
    'November': 'নভেম্বর',
    'December': 'ডিসেম্বর',
    'Jan': 'জানু',
    'Feb': 'ফেব্রু',
    'Mar': 'মার্চ',
    'Apr': 'এপ্রি',
    'Jun': 'জুন',
    'Jul': 'জুলাই',
    'Aug': 'আগস্ট',
    'Sep': 'সেপ্টে',
    'Oct': 'অক্টো',
    'Nov': 'নভে',
    'Dec': 'ডিসে',
    'Mon': 'সোম',
    'Tue': 'মঙ্গল',
    'Wed': 'বুধ',
    'Thu': 'বৃহঃ',
    'Fri': 'শুক্র',
    'Sat': 'শনি',
    'Sun': 'রবি',
  };
}

extension L10nString on String {
  String get tr => L10n.t(this);
}
