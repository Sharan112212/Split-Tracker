import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:tripsplit/core/money/currency.dart';
import 'package:tripsplit/domain/models/enums.dart';
import 'package:tripsplit/domain/models/trip_models.dart';
import 'package:tripsplit/services/pdf_report_service.dart';

Future<pw.Font> _loadFont(String path) async {
  final bytes = await File(path).readAsBytes();
  return pw.Font.ttf(ByteData.sublistView(bytes));
}

void main() {
  test('generates multi-page PDF with bundled Manrope/Oswald fonts, ₹, and Unicode names', () async {
    final regular = await _loadFont('assets/fonts/Manrope-Regular.ttf');
    final semiBold = await _loadFont('assets/fonts/Manrope-SemiBold.ttf');
    final bold = await _loadFont('assets/fonts/Manrope-Bold.ttf');
    final oswald = await _loadFont('assets/fonts/Oswald-SemiBold.ttf');

    final start = DateTime(2026, 12, 1);
    final members = const <MemberRecord>[
      MemberRecord(
        id: 'm1',
        tripId: 't1',
        name: 'Arjun',
        isSelf: true,
        colorIndex: 0,
        sortOrder: 0,
      ),
      MemberRecord(
        id: 'm2',
        tripId: 't1',
        name: 'Zoë',
        isSelf: false,
        colorIndex: 1,
        sortOrder: 1,
      ),
      MemberRecord(
        id: 'm3',
        tripId: 't1',
        name: 'Karthik',
        isSelf: false,
        colorIndex: 2,
        sortOrder: 2,
      ),
    ];

    // 32 expenses to force multi-page layout (long trip!)
    final expenses = List<ExpenseRecord>.generate(32, (i) {
      final date = start.add(Duration(days: i % 8));
      final amount = 150000 + i * 25000;
      final base = amount ~/ 3;
      final rem = amount % 3;
      return ExpenseRecord(
        id: 'e$i',
        tripId: 't1',
        title: 'Day ${i + 1} Expense ₹${amount ~/ 100}',
        amountPaise: amount,
        category: ExpenseCategory.values[i % ExpenseCategory.values.length],
        splitType: SplitType.equal,
        expenseDate: date,
        createdAt: date,
        updatedAt: date,
        payers: <PayerShare>[
          PayerShare(
            memberId: members[i % members.length].id,
            paidPaise: amount,
          ),
        ],
        splits: <SplitAllocation>[
          SplitAllocation(memberId: 'm1', sharePaise: base + (rem > 0 ? 1 : 0)),
          SplitAllocation(memberId: 'm2', sharePaise: base + (rem > 1 ? 1 : 0)),
          SplitAllocation(memberId: 'm3', sharePaise: base),
        ],
      );
    });

    final bundle = TripBundle(
      trip: TripRecord(
        id: 't1',
        name: 'Goa & Coorg Long Trip',
        startDate: start,
        endDate: start.add(const Duration(days: 10)),
        currency: AppCurrency.inr,
        createdAt: start,
        updatedAt: start,
      ),
      members: members,
      expenses: expenses,
      settlements: <SettlementRecord>[
        SettlementRecord(
          id: 'st1',
          tripId: 't1',
          fromMemberId: 'm2',
          toMemberId: 'm1',
          amountPaise: 50000,
          isPaid: true,
          paidAt: start,
          createdAt: start,
        ),
      ],
    );

    final bytes = await PdfReportService.buildTripPdfWithFonts(
      bundle: bundle,
      bodyRegular: regular,
      bodySemiBold: semiBold,
      bodyBold: bold,
      displaySemiBold: oswald,
    );

    // Valid PDF header and substantial multi-page content
    expect(bytes.length, greaterThan(15000));
    final header = ascii.decode(bytes.sublist(0, 5));
    expect(header, '%PDF-');

    // Verify bundled Manrope & Oswald font subsets are embedded in the PDF
    final pdfRaw = latin1.decode(bytes);
    expect(pdfRaw.contains('Manrope'), isTrue);
    expect(pdfRaw.contains('Oswald'), isTrue);
    // Verify multi-page PDF generated more than 1 page object
    final pageMatches = RegExp(r'/Type\s*/Page\b').allMatches(pdfRaw).length;
    expect(pageMatches, greaterThanOrEqualTo(2));
  });
}
