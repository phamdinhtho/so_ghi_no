import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/core/widgets/money_text.dart';
import 'package:so_ghi_no/data/bank_directory.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/features/contact_ledger/widgets/debt_line_row.dart';
import 'package:so_ghi_no/features/delete_settled/delete_settled_dialog.dart';
import 'package:so_ghi_no/features/interest_core/interest_breakdown.dart';
import 'package:so_ghi_no/features/reminder/widgets/reminder_slip_card.dart';
import 'package:so_ghi_no/providers/app_providers.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

import '../../support/money_chars.dart';

/// Where a debt **with interest** shows on screen (`BF-DEBT-04` `REQ-10.1`,
/// `REQ-11.2`, `REQ-11.3`, `AC-DEBT-04-12`, `-46`): gốc and lãi as **two figures,
/// never one merged total**, with the direction still carried by sign, word and
/// colour (rule 4).
///
/// The figures are handed in already computed — these tests are about what is
/// drawn, not about the arithmetic, which `debt_calc_interest_test.dart` pins.
void main() {
  const terms = InterestTerms(
    ratePpm: 27800,
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );

  Debt debt({
    DebtDirection direction = DebtDirection.lend,
    InterestTerms? interest = terms,
  }) => Debt(
    id: 1,
    contactId: 3,
    direction: direction,
    principal: 10000000,
    date: '2026-06-21',
    dueDate: '2027-06-21',
    createdAt: 0,
    interest: interest,
  );

  /// 10.000.000 gốc + 834.000 lãi.
  final split = (
    principal: Van.fromDong(10000000),
    interest: Van.fromDong(834000),
    interestPaid: Van.zero,
    dueRounded: 10834000,
  );

  ReminderSlip slipFor(Debt debt) => (
    debt: debt,
    contact: const Contact(id: 3, name: 'Anh Ba', colorIndex: 0, createdAt: 0),
    figures: (
      paid: 0,
      remaining: 10834000,
      status: DebtStatus.open,
      isOverdue: false,
      daysOverdue: 0,
      isDueSoon: false,
      daysUntilDue: null,
    ),
    payee: null,
    bank: bankForBin(null),
    qrPayload: null,
    purpose: 'Anh Ba tra no',
    alsoOwedToContact: 0,
  );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    List<Override> overrides = const [],
    bool dark = false,
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        currencySymbolProvider.overrideWithValue('đ'),
        // These tests are about the 4-decimal figures: the switch turned on.
        showInterestDecimalsProvider.overrideWithValue(true), ...overrides,
      ],
      child: MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );

  group('dòng khoản trong sổ — gốc và lãi TÁCH RIÊNG (REQ-10.1, BR-57)', () {
    DebtLine line(Debt d) => (
      debt: d,
      figures: (
        paid: 0,
        remaining: 10834000,
        status: DebtStatus.open,
        isOverdue: false,
        daysOverdue: 0,
        isDueSoon: false,
        daysUntilDue: null,
      ),
    );

    testWidgets(
      'có lãi: hiện "gốc …" và "lãi …" thành hai số, cạnh tổng còn lại',
      (tester) async {
        await pump(
          tester,
          DebtLineRow(line: line(debt()), onTap: () {}),
          overrides: [interestBalanceProvider(1).overrideWithValue(split)],
        );

        expect(
          find.text('gốc$nbsp${money('10.000.000,0000')}'),
          findsOneWidget,
        );
        expect(find.text('lãi$nbsp${money('834.000,0000')}'), findsOneWidget);
        // Tổng còn lại vẫn có, có dấu + của chiều phải thu.
        expect(find.text(plusMoney('10.834.000')), findsOneWidget);
      },
    );

    testWidgets('KHÔNG lãi: dòng y hệt trước, không có chữ "gốc"/"lãi"', (
      tester,
    ) async {
      await pump(
        tester,
        DebtLineRow(line: line(debt(interest: null)), onTap: () {}),
      );

      expect(find.textContaining('gốc'), findsNothing);
      expect(find.textContaining('lãi'), findsNothing);
    });

    testWidgets(
      'khoản có lãi đã tất toán: không vẽ gốc/lãi (chỉ còn lịch sử)',
      (tester) async {
        final done = (
          debt: debt(),
          figures: (
            paid: 10834000,
            remaining: 0,
            status: DebtStatus.settled,
            isOverdue: false,
            daysOverdue: 0,
            isDueSoon: false,
            daysUntilDue: null,
          ),
        );
        await pump(
          tester,
          DebtLineRow(line: done, onTap: () {}),
          overrides: [
            interestBalanceProvider(1).overrideWithValue((
              principal: Van.zero,
              interest: Van.zero,
              interestPaid: Van.fromDong(834000),
              dueRounded: 0,
            )),
          ],
        );

        expect(find.textContaining('gốc'), findsNothing);
      },
    );
  });

  group('InterestBreakdown — màn chi tiết (REQ-10, BR-69)', () {
    testWidgets(
      'gốc còn lại, lãi tích luỹ, tất toán hôm nay: ba dòng, có chiều nợ',
      (tester) async {
        await pump(tester, InterestBreakdown(debt: debt(), balance: split));

        expect(find.text('Gốc còn lại'), findsOneWidget);
        expect(find.text('Lãi tích luỹ'), findsOneWidget);
        expect(find.text('Tất toán hôm nay'), findsOneWidget);
        expect(find.text(plusMoney('10.000.000,0000')), findsOneWidget);
        expect(find.text(plusMoney('834.000,0000')), findsWidgets);
        expect(find.text(plusMoney('10.834.000,0000')), findsOneWidget);
        // Chiều nợ bằng CHỮ, không chỉ màu (rule 4).
        expect(find.text('phải thu'), findsOneWidget);
      },
    );

    testWidgets('chiều đi vay: dấu trừ và chữ "phải trả"', (tester) async {
      await pump(
        tester,
        InterestBreakdown(
          debt: debt(direction: DebtDirection.borrow),
          balance: split,
        ),
      );

      expect(find.text(minusMoney('834.000,0000')), findsWidgets);
      expect(find.text('phải trả'), findsOneWidget);
      expect(find.text('phải thu'), findsNothing);
    });

    testWidgets(
      'nút Làm tròn đổi cách HIỆN, bấm lại thì về 4 số thập phân (BR-62)',
      (tester) async {
        final odd = (
          principal: Van.fromDong(10000000),
          interest: const Van(12345666), // 1.234,5666
          interestPaid: Van.zero,
          dueRounded: 10001235,
        );
        await pump(tester, InterestBreakdown(debt: debt(), balance: odd));
        expect(find.text(plusMoney('1.234,5666')), findsWidgets);

        await tester.tap(find.widgetWithText(FilterChip, 'Làm tròn'));
        await tester.pump();
        expect(find.text(plusMoney('1.235')), findsWidgets);
        expect(find.text(plusMoney('10.001.235')), findsWidgets);
        expect(find.text(plusMoney('1.234,5666')), findsNothing);

        await tester.tap(find.widgetWithText(FilterChip, 'Làm tròn'));
        await tester.pump();
        expect(find.text(plusMoney('1.234,5666')), findsWidgets);
      },
    );

    testWidgets(
      'không lãi hoặc đã hết nợ: không hiện dòng "Tất toán hôm nay"',
      (tester) async {
        await pump(
          tester,
          InterestBreakdown(debt: debt(interest: null), balance: null),
        );
        expect(find.byType(Card), findsNothing);
        expect(find.text('Tất toán hôm nay'), findsNothing);

        await pump(
          tester,
          InterestBreakdown(
            debt: debt(),
            balance: (
              principal: Van.zero,
              interest: Van.zero,
              interestPaid: Van.fromDong(834000),
              dueRounded: 0,
            ),
          ),
        );
        expect(find.text('Tất toán hôm nay'), findsNothing);
      },
    );

    testWidgets('dark mode render được', (tester) async {
      await pump(
        tester,
        InterestBreakdown(debt: debt(), balance: split),
        dark: true,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Gốc còn lại'), findsOneWidget);
    });
  });

  group(
    'công tắc "Hiện 4 số sau dấu phẩy" TẮT — mặc định là đồng nguyên (BR-62)',
    () {
      final off = showInterestDecimalsProvider.overrideWithValue(false);

      /// 1.234,5666 đồng lãi: đủ lẻ để phân biệt làm tròn với không làm tròn.
      final odd = (
        principal: Van.fromDong(10000000),
        interest: const Van(12345666),
        interestPaid: Van.zero,
        dueRounded: 10001235,
      );

      DebtLine line() => (
        debt: debt(),
        figures: (
          paid: 0,
          remaining: 10834000,
          status: DebtStatus.open,
          isOverdue: false,
          daysOverdue: 0,
          isDueSoon: false,
          daysUntilDue: null,
        ),
      );

      testWidgets('dòng khoản trong sổ: "gốc …" và "lãi …" là đồng nguyên', (
        tester,
      ) async {
        await pump(
          tester,
          DebtLineRow(line: line(), onTap: () {}),
          overrides: [off, interestBalanceProvider(1).overrideWithValue(split)],
        );

        expect(find.text('gốc$nbsp${money('10.000.000')}'), findsOneWidget);
        expect(find.text('lãi$nbsp${money('834.000')}'), findsOneWidget);
        expect(find.textContaining(',0000'), findsNothing);
      });

      testWidgets(
        'màn chi tiết: đồng nguyên, chip Làm tròn đang BẬT sẵn, bấm để '
        'xem đủ 4 số',
        (tester) async {
          await pump(
            tester,
            InterestBreakdown(debt: debt(), balance: odd),
            overrides: [off],
          );

          expect(find.text(plusMoney('1.235')), findsWidgets);
          expect(find.text(plusMoney('1.234,5666')), findsNothing);
          expect(find.text('Đã làm tròn về đồng.'), findsOneWidget);
          expect(
            tester
                .widget<FilterChip>(find.widgetWithText(FilterChip, 'Làm tròn'))
                .selected,
            isTrue,
          );

          // Người dùng muốn nhìn con số thật cho MÀN NÀY: chạm chip.
          await tester.tap(find.widgetWithText(FilterChip, 'Làm tròn'));
          await tester.pump();
          expect(find.text(plusMoney('1.234,5666')), findsWidgets);
          expect(find.text('Lãi giữ 4 số thập phân.'), findsOneWidget);
        },
      );

      testWidgets('công tắc BẬT: màn chi tiết hiện 4 số ngay, chip chưa chọn', (
        tester,
      ) async {
        await pump(tester, InterestBreakdown(debt: debt(), balance: odd));

        expect(find.text(plusMoney('1.234,5666')), findsWidgets);
        expect(
          tester
              .widget<FilterChip>(find.widgetWithText(FilterChip, 'Làm tròn'))
              .selected,
          isFalse,
        );
      });

      testWidgets('phiếu nhắc nợ: mặc định in đồng nguyên', (tester) async {
        await pump(
          tester,
          ReminderSlipCard(slip: slipFor(debt()), interest: split),
        );

        expect(find.text(money('10.000.000')), findsWidgets);
        expect(find.text(money('834.000')), findsOneWidget);
        expect(find.textContaining(',0000'), findsNothing);
      });

      testWidgets('MoneyText.van không nói gì, công tắc TẮT: đồng nguyên', (
        tester,
      ) async {
        await pump(
          tester,
          const MoneyText.van(
            van: Van(12345666), // 1.234,5666
            direction: DebtDirection.lend,
          ),
          overrides: [off],
        );

        expect(find.text(plusMoney('1.235')), findsOneWidget);
      });

      testWidgets('MoneyText.van không nói gì, công tắc BẬT: đủ 4 số', (
        tester,
      ) async {
        await pump(
          tester,
          const MoneyText.van(
            van: Van(12345666),
            direction: DebtDirection.lend,
          ),
        );

        expect(find.text(plusMoney('1.234,5666')), findsOneWidget);
      });

      testWidgets('MoneyText.van có rounded rõ ràng thì KHÔNG theo công tắc', (
        tester,
      ) async {
        await pump(
          tester,
          const MoneyText.van(
            van: Van(12345666),
            direction: DebtDirection.lend,
            rounded: false,
          ),
          overrides: [off],
        );

        expect(find.text(plusMoney('1.234,5666')), findsOneWidget);
      });
    },
  );

  group('phiếu nhắc nợ — gốc, lãi, tổng (REQ-11.2, AC-DEBT-04-12)', () {
    ReminderSlip slip({InterestTerms? interest = terms}) => (
      debt: debt(interest: interest),
      contact: const Contact(
        id: 3,
        name: 'Anh Ba',
        colorIndex: 0,
        createdAt: 0,
      ),
      figures: (
        paid: 0,
        remaining: 10834000,
        status: DebtStatus.open,
        isOverdue: false,
        daysOverdue: 0,
        isDueSoon: false,
        daysUntilDue: null,
      ),
      payee: null,
      bank: bankForBin(null),
      qrPayload: null,
      purpose: 'Anh Ba tra no',
      alsoOwedToContact: 0,
    );

    testWidgets(
      'có lãi: in gốc còn lại và lãi tích luỹ thành hai dòng, tổng làm tròn ở trên',
      (tester) async {
        await pump(
          tester,
          ReminderSlipCard(
            slip: slip(),
            interest: split,
            showInterestDecimals: true,
          ),
        );

        expect(find.text('Gốc còn lại'), findsOneWidget);
        expect(find.text(money('10.000.000,0000')), findsOneWidget);
        expect(find.text('Lãi tích luỹ'), findsOneWidget);
        expect(find.text(money('834.000,0000')), findsOneWidget);
        // Số tiền phải chuyển là đồng nguyên (chuyển khoản không nhận 0,4322 đồng).
        expect(find.text(money('10.834.000')), findsOneWidget);
      },
    );

    testWidgets('không lãi: phiếu y hệt trước, không thêm dòng nào', (
      tester,
    ) async {
      await pump(tester, ReminderSlipCard(slip: slip(interest: null)));

      expect(find.text('Gốc còn lại'), findsNothing);
      expect(find.text('Lãi tích luỹ'), findsNothing);
    });
  });

  group(
    'hộp xác nhận xoá nhiều khoản — nêu cả lãi đã trả (REQ-11.3, AC-DEBT-04-46)',
    () {
      const plan = (
        debtIds: {1, 2},
        paymentCount: 3,
        lendPrincipal: 20000000,
        borrowPrincipal: 5000000,
        wholeContact: false,
      );

      testWidgets(
        'mỗi chiều một dòng lãi đã trả, tách riêng, không cộng lẫn (BR-21)',
        (tester) async {
          await pump(
            tester,
            DeleteSettledDialog(
              plan: plan,
              contactName: 'Anh Ba',
              interestPaid: (
                lend: Van.fromDong(1668000),
                borrow: Van.fromDong(50000),
              ),
            ),
          );

          expect(find.text('Trong đó lãi Anh Ba đã trả'), findsOneWidget);
          expect(find.text('Trong đó lãi bạn đã trả Anh Ba'), findsOneWidget);
          expect(find.text(plusMoney('1.668.000,0000')), findsOneWidget);
          expect(find.text(minusMoney('50.000,0000')), findsOneWidget);
          // Không có số nào là tổng hai chiều.
          expect(find.text(plusMoney('1.718.000,0000')), findsNothing);
          expect(find.text(plusMoney('1.618.000,0000')), findsNothing);
        },
      );

      testWidgets('không có lãi trong các khoản: hộp y hệt trước', (
        tester,
      ) async {
        await pump(
          tester,
          const DeleteSettledDialog(plan: plan, contactName: 'Anh Ba'),
        );

        expect(find.textContaining('lãi'), findsNothing);
      });

      testWidgets('chỉ một chiều có lãi thì chỉ một dòng', (tester) async {
        await pump(
          tester,
          DeleteSettledDialog(
            plan: plan,
            contactName: 'Anh Ba',
            interestPaid: (lend: Van.fromDong(1668000), borrow: Van.zero),
          ),
        );

        expect(find.text('Trong đó lãi Anh Ba đã trả'), findsOneWidget);
        expect(find.textContaining('lãi bạn đã trả'), findsNothing);
      });
    },
  );
}
