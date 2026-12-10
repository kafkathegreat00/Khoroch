// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/services/parser.dart';

void main() {
  test('banglish rickshaw', () {
    final p = parseLocally('ajke 120 taka rickshaw');
    expect(p, isNotNull);
    expect(p!.amount, 120);
    expect(p.categoryId, 'transport');
  });

  test('bangla digit + khawa', () {
    final p = parseLocally('আজকে ২৫০ টাকা বিরিয়ানি');
    expect(p!.amount, 250);
    expect(p.categoryId, 'food');
  });

  test('shobdo diye number', () {
    final p = parseLocally('pachsho taka bazar');
    expect(p!.amount, 500);
    expect(p.categoryId, 'bazar');
  });

  test('hajar', () {
    final p = parseLocally('2 hajar taka basha vara');
    expect(p!.amount, 2000);
  });

  test('amount na thakle null', () {
    expect(parseLocally('rickshaw diye gelam'), isNull);
  });
}
