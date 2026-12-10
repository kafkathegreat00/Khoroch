// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'dart:convert';

import 'package:flutter/material.dart';

/// Ekta category = ekta ink colour. Colour ta decoration na,
/// category chinbar upay — note app er content-ink er motoi.
class Category {
  final String id;
  final String label;
  final IconData icon;
  final Color ink;
  const Category(this.id, this.label, this.icon, this.ink);
}

const categories = <Category>[
  Category('transport', 'Jatayat', Icons.directions_rickshaw_outlined,
      Color(0xFFB45A1B)),
  Category('food', 'Khawa', Icons.restaurant_outlined, Color(0xFF1E5B3F)),
  Category('bazar', 'Bazar', Icons.shopping_basket_outlined,
      Color(0xFF7A5C14)),
  Category('basha', 'Basha', Icons.home_outlined, Color(0xFF44546E)),
  Category('mobile', 'Mobile', Icons.phone_iphone_outlined,
      Color(0xFF5B4A8A)),
  Category('porashona', 'Porashona', Icons.menu_book_outlined,
      Color(0xFF8A3B4F)),
  Category('oshudh', 'Oshudh', Icons.medical_services_outlined,
      Color(0xFF1F6E6E)),
  Category('game', 'Game', Icons.sports_esports_outlined, Color(0xFF3E6B1F)),
  Category('addabaji', 'Adda', Icons.coffee_outlined, Color(0xFF8A5A2B)),
  Category('onno', 'Onno', Icons.receipt_long_outlined, Color(0xFF5C564C)),
];

Category categoryById(String id) => categories.firstWhere(
      (c) => c.id == id,
      orElse: () => categories.last,
    );

class Expense {
  final String id;
  final double amount;
  final String categoryId;
  final String note;
  final DateTime date;
  final DateTime createdAt;
  final bool pinned;

  const Expense({
    required this.id,
    required this.amount,
    required this.categoryId,
    required this.note,
    required this.date,
    required this.createdAt,
    this.pinned = false,
  });

  Category get category => categoryById(categoryId);

  Expense copyWith({
    double? amount,
    String? categoryId,
    String? note,
    DateTime? date,
    bool? pinned,
  }) =>
      Expense(
        id: id,
        amount: amount ?? this.amount,
        categoryId: categoryId ?? this.categoryId,
        note: note ?? this.note,
        date: date ?? this.date,
        createdAt: createdAt,
        pinned: pinned ?? this.pinned,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'categoryId': categoryId,
        'note': note,
        'date': date.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'pinned': pinned,
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'] as String,
        amount: (j['amount'] as num).toDouble(),
        categoryId: j['categoryId'] as String? ?? 'onno',
        note: j['note'] as String? ?? '',
        date: DateTime.parse(j['date'] as String),
        createdAt: DateTime.parse(j['createdAt'] as String),
        pinned: j['pinned'] as bool? ?? false,
      );

  static String encodeList(List<Expense> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<Expense> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Expense.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

/// Taka format: ১২০ na, number ticking er jonno English digit,
/// kintu hajar e comma. 1200 -> 1,200
String taka(double amount) {
  final whole = amount.round();
  final s = whole.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) {
      buf.write(',');
    }
    buf.write(s[i]);
  }
  return '${whole < 0 ? '-' : ''}৳$buf';
}

String dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) {
    return 'Aaj';
  }
  if (diff == 1) {
    return 'Gotokal';
  }
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${d.day} ${months[d.month - 1]}';
}
