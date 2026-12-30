import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/money/money_input.dart';
import '../core/utils/date_formatters.dart';
import '../domain/logic/balance_calculator.dart';
import '../domain/logic/summary_calculator.dart';
import '../domain/models/trip_models.dart';

/// Generates an offline multi-page TripSplit PDF report using bundled
/// Manrope and Oswald fonts (full ₹, €, £, $ and Unicode name support).
class PdfReportService {
  const PdfReportService._();

  static const PdfColor _plum = PdfColor.fromInt(0xFF463032);
  static const PdfColor _rose = PdfColor.fromInt(0xFFA83D56);
  static const PdfColor _bgSoft = PdfColor.fromInt(0xFFF6F0EF);
  static const PdfColor _ink = PdfColor.fromInt(0xFF1C1C1C);
  static const PdfColor _muted = PdfColor.fromInt(0xFF625858);
  static const PdfColor _border = PdfColor.fromInt(0xFFD9CECD);
  static const PdfColor _getsBack = PdfColor.fromInt(0xFF2F6F5C);
  static const PdfColor _owes = PdfColor.fromInt(0xFFB03A2E);

  /// Generates PDF bytes for [bundle] loading bundled TTFs from `rootBundle`.
  static Future<Uint8List> buildTripPdf(TripBundle bundle) async {
    final manropeRegular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Manrope-Regular.ttf'),
    );
    final manropeSemiBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Manrope-SemiBold.ttf'),
    );
    final manropeBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Manrope-Bold.ttf'),
    );
    final oswaldSemiBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Oswald-SemiBold.ttf'),
    );

    return buildTripPdfWithFonts(
      bundle: bundle,
      bodyRegular: manropeRegular,
      bodySemiBold: manropeSemiBold,
      bodyBold: manropeBold,
      displaySemiBold: oswaldSemiBold,
    );
  }

  /// Pure PDF builder accepting pre-loaded [pw.Font] instances (also used by
  /// unit tests running directly off `assets/fonts/`).
  static Future<Uint8List> buildTripPdfWithFonts({
    required TripBundle bundle,
    required pw.Font bodyRegular,
    required pw.Font bodySemiBold,
    required pw.Font bodyBold,
    required pw.Font displaySemiBold,
  }) async {
    final currency = bundle.trip.currency;
    final balances = BalanceCalculator.calculateBalances(bundle);
    final suggestions = BalanceCalculator.suggestSettlements(balances);
    final summary = SummaryCalculator.calculate(bundle);
    final paidSettlements =
        bundle.settlements.where((s) => s.isPaid).toList(growable: false);

    final doc = pw.Document(
      title: '${bundle.trip.name} — TripSplit Report',
      author: 'TripSplit (Offline)',
      theme: pw.ThemeData.withFont(
        base: bodyRegular,
        bold: bodyBold,
        fontFallback: <pw.Font>[bodyRegular, displaySemiBold],
      ),
    );

    final sortedExpenses = List<ExpenseRecord>.from(bundle.expenses)
      ..sort((a, b) {
        final d = b.expenseDate.compareTo(a.expenseDate);
        return d != 0 ? d : b.createdAt.compareTo(a.createdAt);
      });

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 10),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: <pw.Widget>[
              pw.Text(
                'Generated offline by TripSplit',
                style: pw.TextStyle(font: bodyRegular, fontSize: 9, color: _muted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(font: bodySemiBold, fontSize: 9, color: _muted),
              ),
            ],
          ),
        ),
        build: (context) => <pw.Widget>[
          // Hero header
          pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: _plum,
              borderRadius: pw.BorderRadius.circular(14),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: <pw.Widget>[
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: <pw.Widget>[
                      pw.Text(
                        'TRIPSPLIT REPORT',
                        style: pw.TextStyle(
                          font: bodySemiBold,
                          fontSize: 9,
                          letterSpacing: 1.4,
                          color: const PdfColor.fromInt(0xFFE08A9C),
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        bundle.trip.name,
                        style: pw.TextStyle(
                          font: bodyBold,
                          fontSize: 22,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        '${DateFormatters.tripRange(bundle.trip.startDate, bundle.trip.endDate)} · '
                        '${bundle.members.length} members · ${currency.code}',
                        style: pw.TextStyle(
                          font: bodyRegular,
                          fontSize: 10.5,
                          color: const PdfColor.fromInt(0xFFEDE4E3),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 16),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: <pw.Widget>[
                    pw.Text(
                      'Total spent',
                      style: pw.TextStyle(
                        font: bodyRegular,
                        fontSize: 10,
                        color: const PdfColor.fromInt(0xFFEDE4E3),
                      ),
                    ),
                    pw.Text(
                      currency.format(summary.totalSpentPaise),
                      style: pw.TextStyle(
                        font: displaySemiBold,
                        fontSize: 28,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Avg ${currency.format(summary.averagePerPersonPaise)} / person',
                      style: pw.TextStyle(
                        font: bodySemiBold,
                        fontSize: 9.5,
                        color: const PdfColor.fromInt(0xFFE08A9C),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // Who pays whom
          _sectionTitle('Who pays whom', bodyBold),
          if (suggestions.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: _bgSoft,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: _border),
              ),
              child: pw.Text(
                'Everyone is settled! ${currency.format(0)} owed.',
                style: pw.TextStyle(
                  font: bodySemiBold,
                  fontSize: 11,
                  color: _getsBack,
                ),
              ),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: _border, width: 0.6),
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(1.4),
              },
              children: <pw.TableRow>[
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: _bgSoft),
                  children: <pw.Widget>[
                    _cell('Transfer', bodySemiBold, fontSize: 9.5, color: _muted),
                    _cell(
                      'Amount',
                      bodySemiBold,
                      fontSize: 9.5,
                      color: _muted,
                      align: pw.TextAlign.right,
                    ),
                  ],
                ),
                ...suggestions.map(
                  (s) => pw.TableRow(
                    children: <pw.Widget>[
                      _cell(
                        '${s.fromMember.name} pays ${s.toMember.name}',
                        bodySemiBold,
                      ),
                      _cell(
                        currency.format(s.amountPaise),
                        displaySemiBold,
                        fontSize: 12,
                        color: _rose,
                        align: pw.TextAlign.right,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          pw.SizedBox(height: 16),

          // Member balances
          _sectionTitle('Member balances', bodyBold),
          pw.Table(
            border: pw.TableBorder.all(color: _border, width: 0.6),
            columnWidths: const <int, pw.TableColumnWidth>{
              0: pw.FlexColumnWidth(2.4),
              1: pw.FlexColumnWidth(1.2),
              2: pw.FlexColumnWidth(1.2),
              3: pw.FlexColumnWidth(1.3),
            },
            children: <pw.TableRow>[
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: _bgSoft),
                children: <pw.Widget>[
                  _cell('Member', bodySemiBold, fontSize: 9.5, color: _muted),
                  _cell(
                    'Paid',
                    bodySemiBold,
                    fontSize: 9.5,
                    color: _muted,
                    align: pw.TextAlign.right,
                  ),
                  _cell(
                    'Share',
                    bodySemiBold,
                    fontSize: 9.5,
                    color: _muted,
                    align: pw.TextAlign.right,
                  ),
                  _cell(
                    'Net balance',
                    bodySemiBold,
                    fontSize: 9.5,
                    color: _muted,
                    align: pw.TextAlign.right,
                  ),
                ],
              ),
              ...balances.map(
                (b) => pw.TableRow(
                  children: <pw.Widget>[
                    _cell(b.member.displayName, bodySemiBold),
                    _cell(
                      currency.format(b.totalPaidPaise),
                      bodyRegular,
                      align: pw.TextAlign.right,
                    ),
                    _cell(
                      currency.format(b.totalSharePaise),
                      bodyRegular,
                      align: pw.TextAlign.right,
                    ),
                    _cell(
                      b.isSettled
                          ? 'Settled (${currency.format(0)})'
                          : currency.format(b.netPaise, showSign: true),
                      displaySemiBold,
                      fontSize: 11,
                      color: b.getsBack
                          ? _getsBack
                          : (b.owes ? _owes : _muted),
                      align: pw.TextAlign.right,
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (paidSettlements.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 16),
            _sectionTitle('Settled payments', bodyBold),
            pw.Table(
              border: pw.TableBorder.all(color: _border, width: 0.6),
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(1.4),
              },
              children: paidSettlements.map((st) {
                final from =
                    bundle.memberById(st.fromMemberId)?.name ?? 'Member';
                final to = bundle.memberById(st.toMemberId)?.name ?? 'Member';
                return pw.TableRow(
                  children: <pw.Widget>[
                    _cell('$from paid $to', bodyRegular),
                    _cell(
                      currency.format(st.amountPaise),
                      displaySemiBold,
                      fontSize: 11,
                      color: _getsBack,
                      align: pw.TextAlign.right,
                    ),
                  ],
                );
              }).toList(growable: false),
            ),
          ],

          if (summary.categories.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 16),
            _sectionTitle('Category breakdown', bodyBold),
            pw.Table(
              border: pw.TableBorder.all(color: _border, width: 0.6),
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FlexColumnWidth(2.4),
                1: pw.FlexColumnWidth(1.1),
                2: pw.FlexColumnWidth(1.3),
              },
              children: summary.categories.map((item) {
                return pw.TableRow(
                  children: <pw.Widget>[
                    _cell(
                      '${item.category.label} (${item.expenseCount})',
                      bodySemiBold,
                    ),
                    _cell(
                      MoneyInput.formatPercent(item.percentageBasisPoints),
                      bodyRegular,
                      color: _muted,
                      align: pw.TextAlign.right,
                    ),
                    _cell(
                      currency.format(item.amountPaise),
                      displaySemiBold,
                      fontSize: 11,
                      align: pw.TextAlign.right,
                    ),
                  ],
                );
              }).toList(growable: false),
            ),
          ],

          pw.SizedBox(height: 16),
          _sectionTitle('Expenses (${sortedExpenses.length})', bodyBold),
          if (sortedExpenses.isEmpty)
            pw.Text(
              'No expenses recorded.',
              style: pw.TextStyle(font: bodyRegular, fontSize: 10.5, color: _muted),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: _border, width: 0.6),
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FlexColumnWidth(1.2),
                1: pw.FlexColumnWidth(2.3),
                2: pw.FlexColumnWidth(1.2),
                3: pw.FlexColumnWidth(1.8),
                4: pw.FlexColumnWidth(1.3),
              },
              children: <pw.TableRow>[
                pw.TableRow(
                  repeat: true,
                  decoration: const pw.BoxDecoration(color: _bgSoft),
                  children: <pw.Widget>[
                    _cell('Date', bodySemiBold, fontSize: 9, color: _muted),
                    _cell('Expense', bodySemiBold, fontSize: 9, color: _muted),
                    _cell('Category', bodySemiBold, fontSize: 9, color: _muted),
                    _cell('Paid by', bodySemiBold, fontSize: 9, color: _muted),
                    _cell(
                      'Amount',
                      bodySemiBold,
                      fontSize: 9,
                      color: _muted,
                      align: pw.TextAlign.right,
                    ),
                  ],
                ),
                ...sortedExpenses.map((e) {
                  final payersText = e.payers
                      .map((p) {
                        final n =
                            bundle.memberById(p.memberId)?.name ?? 'Member';
                        return e.payers.length > 1
                            ? '$n (${currency.format(p.paidPaise)})'
                            : n;
                      })
                      .join(', ');
                  return pw.TableRow(
                    children: <pw.Widget>[
                      _cell(
                        DateFormatters.dayHeader(e.expenseDate),
                        bodyRegular,
                        fontSize: 9,
                        color: _muted,
                      ),
                      _cell(e.title, bodySemiBold, fontSize: 9.5),
                      _cell(e.category.label, bodyRegular, fontSize: 9),
                      _cell(payersText, bodyRegular, fontSize: 9),
                      _cell(
                        currency.format(e.amountPaise),
                        displaySemiBold,
                        fontSize: 10.5,
                        align: pw.TextAlign.right,
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _sectionTitle(String title, pw.Font font) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(
        title,
        style: pw.TextStyle(font: font, fontSize: 12.5, color: _ink),
      ),
    );
  }

  static pw.Widget _cell(
    String text,
    pw.Font font, {
    double fontSize = 10,
    PdfColor color = _ink,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(font: font, fontSize: fontSize, color: color),
      ),
    );
  }
}
