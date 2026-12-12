// ignore_for_file: type=lint
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/services/parser.dart';

void main() {
  test('Bangla corpus', () {
    final a = parseLocallyAll('rickshaw ৬০');
    expect(a.single.amount, 60);
    expect(a.single.categoryId, 'transport');
    final b = parseLocallyAll('cha 20 taka');
    expect(b.single.amount, 20);
    expect(b.single.categoryId, 'food');
    final c = parseLocallyAll('gotokal bazar 850');
    expect(c.single.amount, 850);
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    expect(c.single.date.day, yesterday.day);
    final d = parseLocallyAll('bKash e 500 pathailam na ashole 400');
    expect(d.single.amount, 400);
    expect(d.single.wallet, 'bKash');
  });
  test('transfer + low confidence', () {
    final t = parseLocallyAll('bkash theke cash out 500');
    expect(t.single.isTransfer, isTrue);
    final u = parseLocallyAll('xyzqq 123');
    expect(u.single.confidence, lessThan(0.7));
  });
}
