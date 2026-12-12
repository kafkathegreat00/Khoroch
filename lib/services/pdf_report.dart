// ignore_for_file: type=lint
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/expense.dart';
import 'store.dart';

/// Insights PDF report (Salman): month summary, income vs
/// expense, category totals, top entries, debts. Cream / dark
/// espresso / orange to match the app. "Tk" instead of ৳ — the
/// built-in PDF font has no taka glyph.
const _espresso = PdfColor.fromInt(0xFF2A1D16);
const _orange = PdfColor.fromInt(0xFFD96C27);
const _cream = PdfColor.fromInt(0xFFFAF3E7);
const _muted = PdfColor.fromInt(0xFF7D6B5D);
const _steel = PdfColor.fromInt(0xFF66713B);

String _tk(double v) => 'Tk ${v.abs().toStringAsFixed(v % 1 == 0 ? 0 : 2)}';

String _clean(String s) =>
    s.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim().isEmpty
        ? 'Entry'
        : s.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

Future<Uint8List> buildInsightsPdf(Store store) async {
  final now = DateTime.now();
  final doc = pw.Document(title: 'Khoroch report');
  final cats = store.monthByCategory;
  final top = store.expenses
      .where((e) =>
          !e.isIncome &&
          !e.isTransfer &&
          e.date.year == now.year &&
          e.date.month == now.month)
      .toList()
    ..sort((a, b) => b.amount.compareTo(a.amount));
  final debts = store.unsettledDebts;

  pw.Widget heading(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
        child: pw.Text(t,
            style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
                color: _espresso)),
      );
  pw.Widget row(String a, String b, {bool bold = false, PdfColor? color}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
                child: pw.Text(a,
                    style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight:
                            bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                        color: color ?? _espresso))),
            pw.Text(b,
                style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight:
                        bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                    color: color ?? _espresso)),
          ],
        ),
      );

  doc.addPage(
    pw.MultiPage(
      pageTheme: const pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(36),
        buildBackground: null,
      ),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(18),
          decoration: pw.BoxDecoration(
            color: _espresso,
            borderRadius: pw.BorderRadius.circular(14),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('KHOROCH',
                  style: pw.TextStyle(
                      fontSize: 26,
                      fontWeight: pw.FontWeight.bold,
                      color: _cream)),
              pw.SizedBox(height: 4),
              pw.Text(
                  '${_months[now.month - 1]} ${now.year} report · ${_clean(store.userName)}',
                  style: const pw.TextStyle(fontSize: 12, color: _cream)),
              pw.SizedBox(height: 10),
              pw.Text(
                  store.monthlyBudget > 0
                      ? 'Left to spend: ${_tk(store.monthlyBudget - store.monthTotal)}'
                      : 'Spent this month: ${_tk(store.monthSpent)}',
                  style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: _orange)),
            ],
          ),
        ),
        heading('Month summary'),
        row('Spent', _tk(store.monthSpent), bold: true),
        row('Income', _tk(store.monthIncome), color: _steel),
        row('Net (spent - income)', _tk(store.monthTotal)),
        if (store.monthlyBudget > 0) row('Budget', _tk(store.monthlyBudget)),
        row('Daily average', _tk(store.dailyAverageThisMonth)),
        if (store.safeToSpendPerDay != null)
          row('Safe to use per day', _tk(store.safeToSpendPerDay!)),
        heading('Income vs expense'),
        row('Income', _tk(store.monthIncome), color: _steel),
        row('Expense', _tk(store.monthSpent), color: _orange),
        heading('Category totals'),
        if (cats.isEmpty) pw.Text('No spending yet this month.'),
        for (final e in cats)
          row(store.categoryById(e.key).label, _tk(e.value)),
        heading('Top entries'),
        if (top.isEmpty) pw.Text('No entries yet this month.'),
        for (final e in top.take(10))
          row('${_clean(e.note)} · ${store.categoryById(e.categoryId).label} · ${e.date.day}/${e.date.month}',
              _tk(e.amount)),
        heading('Debts'),
        row('Owed to you', _tk(store.totalOwedToMe), color: _steel),
        row('You owe', _tk(store.totalIOwe), color: _orange),
        if (debts.isEmpty) pw.Text('No unsettled debts.'),
        for (final d in debts)
          row('${_clean(d.person)} — ${d.direction == DebtDirection.owedToMe ? 'owes you' : 'you owe'}',
              _tk(d.amount)),
        pw.SizedBox(height: 24),
        pw.Text('Made by Naimur Rahman · Khoroch',
            style: const pw.TextStyle(fontSize: 9, color: _muted)),
      ],
    ),
  );
  return doc.save();
}

String insightsPdfFilename() {
  final now = DateTime.now();
  return 'khoroch-${now.year}-${now.month.toString().padLeft(2, '0')}.pdf';
}
