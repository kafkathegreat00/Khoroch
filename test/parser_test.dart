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
