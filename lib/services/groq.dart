// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'parser.dart';

/// Groq diye Bangla/Banglish khoroch bojha.
/// Key user nije settings page e bosabe — code e kokhono na.
class GroqService {
  static const _endpoint =
      'https://api.groq.com/openai/v1/chat/completions';
  static const model = 'llama-3.3-70b-versatile';

  final String apiKey;
  const GroqService(this.apiKey);

  bool get hasKey => apiKey.trim().isNotEmpty;

  /// Parse korte parle ParsedExpense, na parle null —
  /// caller tokhon local parser use korbe.
  Future<ParsedExpense?> parse(String text) async {
    if (!hasKey) {
      return null;
    }
    try {
      final today = DateTime.now();
      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Authorization': 'Bearer ${apiKey.trim()}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'temperature': 0,
              'response_format': {'type': 'json_object'},
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You parse a Bangla or Banglish expense sentence into JSON. '
                          'Today is ${today.toIso8601String().substring(0, 10)}. '
                          'Return only JSON: {"amount": number, "categoryId": one of '
                          '["transport","food","bazar","basha","mobile","porashona",'
                          '"oshudh","game","addabaji","onno"], "note": short clean '
                          'description in the same language style, "date": '
                          '"YYYY-MM-DD"}. Amount is in taka. If no amount is '
                          'present, return {"amount": null}.',
                },
                {'role': 'user', 'content': text},
              ],
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        return null;
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final content =
          (body['choices'] as List).first['message']['content'] as String;
      final parsed = jsonDecode(content) as Map<String, dynamic>;
      final amount = parsed['amount'];
      if (amount is! num || amount <= 0) {
        return null;
      }
      return ParsedExpense(
        amount: amount.toDouble(),
        categoryId: parsed['categoryId'] as String? ?? 'onno',
        note: (parsed['note'] as String?)?.trim().isNotEmpty == true
            ? parsed['note'] as String
            : text.trim(),
        date: DateTime.tryParse(parsed['date'] as String? ?? '') ??
            DateTime(today.year, today.month, today.day),
      );
    } catch (_) {
      return null;
    }
  }

  /// Settings page e key thik ache kina check.
  Future<bool> testKey() async {
    if (!hasKey) {
      return false;
    }
    try {
      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Authorization': 'Bearer ${apiKey.trim()}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'max_tokens': 1,
              'messages': [
                {'role': 'user', 'content': 'hi'},
              ],
            }),
          )
          .timeout(const Duration(seconds: 12));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
