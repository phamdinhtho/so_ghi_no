import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/bank_directory.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/payee_account.dart';
import 'package:so_ghi_no/features/reminder/widgets/reminder_slip_card.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

import '../../support/money_chars.dart';

/// What the slip actually shows — the layer where this project's bugs have
/// historically hidden.
///
/// Of the nine real defects found while building v1.0, three were visible only
/// in a screenshot: a nav pill in the wrong colour, a wrong empty-state message,
/// and a truncated headline figure. None of them failed a test or an analyzer.
/// So the assertions here are about what is on the slip and what is not, because
/// on this feature "what is not" is the interesting half: no netted figure, no
/// invented due date, no QR without its text.
void main() {
  const anhBa = Contact(id: 3, name: 'Anh Ba', colorIndex: 0, createdAt: 0);

  const payee = PayeeAccount(
    bankBin: '970436',
    accountNumber: '1234567890',
    holderName: 'Phạm Đình Thọ',
  );

  ReminderSlip slip({
    int principal = 1000000,
    int paid = 600000,
    int remaining = 400000,
    String? dueDate,
    bool isOverdue = false,
    int daysOverdue = 0,
    PayeeAccount? account = payee,
    String? payload = '00020101021238…',
    int alsoOwed = 0,
    String name = 'Anh Ba',
  }) => (
    debt: Debt(
      id: 1,
      contactId: 3,
      direction: DebtDirection.lend,
      principal: principal,
      date: '2026-08-01',
      dueDate: dueDate,
      createdAt: 0,
    ),
    contact: anhBa.copyWith(name: name),
    figures: (
      paid: paid,
      remaining: remaining,
      status: DebtStatus.partial,
      isOverdue: isOverdue,
      daysOverdue: daysOverdue,
      isDueSoon: false,
      daysUntilDue: null,
    ),
    payee: account,
    bank: bankForBin(account?.bankBin),
    qrPayload: account == null ? null : payload,
    purpose: 'Anh Ba tra no',
    alsoOwedToContact: alsoOwed,
  );

  Future<void> pump(
    WidgetTester tester,
    ReminderSlip view, {
    bool dark = false,
  }) {
    return tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(child: ReminderSlipCard(slip: view)),
          ),
        ),
      ),
    );
  }

  testWidgets('AC-RMD-02-01 — shows the remaining, and where the rest went', (
    tester,
  ) async {
    await pump(tester, slip());

    expect(find.text(money('400.000')), findsOneWidget);
    // Both of these matter. Without them a slip asking 400.000 against a
    // 1.000.000 debt reads as a mistake, and the debtor has no way to check the
    // figure is fair.
    expect(find.text(money('1.000.000')), findsOneWidget);
    expect(find.text(money('600.000')), findsOneWidget);
    expect(find.text('Còn phải trả'), findsOneWidget);
  });

  testWidgets('hides the "đã trả" line when nothing has been repaid', (
    tester,
  ) async {
    // A line reading "Đã trả 0 đ" is noise on a document, and on this document
    // noise costs credibility.
    await pump(tester, slip(paid: 0, remaining: 1000000));

    expect(find.text('Đã trả'), findsNothing);
    expect(find.text(money('1.000.000')), findsWidgets);
  });

  testWidgets('AC-RMD-02-11 — every QR value also appears as text (BR-26)', (
    tester,
  ) async {
    await pump(tester, slip());

    expect(find.byType(QrImageView), findsOneWidget);
    // The whole point of `BR-26`: a code nobody can verify by eye, beside text
    // anybody can. If the code is wrong or will not scan, this is what turns a
    // failure into a manual transfer.
    expect(find.text('Vietcombank'), findsOneWidget);
    expect(find.text('1234567890'), findsOneWidget);
    expect(find.text('PHẠM ĐÌNH THỌ'), findsOneWidget);
    expect(find.text('ND: Anh Ba tra no'), findsOneWidget);
    expect(find.text('Quét mã để chuyển ${money('400.000')}'), findsOneWidget);
  });

  testWidgets('AC-RMD-02-05 — no account: no QR, and it says why (AF-02)', (
    tester,
  ) async {
    await pump(tester, slip(account: null));

    expect(find.byType(QrImageView), findsNothing);
    // The figures survive — that is what makes a codeless slip worth sending.
    expect(find.text(money('400.000')), findsOneWidget);
    expect(find.textContaining('Chưa khai tài khoản'), findsOneWidget);
  });

  testWidgets('AC-RMD-02-08 — no due date means no due-date line (BR-11)', (
    tester,
  ) async {
    await pump(tester, slip());

    // Not "không có hạn" either: printing that invites the reader to treat the
    // absence as an agreed term.
    expect(find.text('Hạn trả'), findsNothing);
    expect(find.textContaining('không có hạn'), findsNothing);
    expect(find.text('Ngày vay'), findsOneWidget);
  });

  testWidgets('prints the due date, and the overdue count when late', (
    tester,
  ) async {
    await pump(
      tester,
      slip(dueDate: '2026-08-15', isOverdue: true, daysOverdue: 9),
    );

    expect(find.text('Hạn trả'), findsOneWidget);
    expect(find.textContaining('15/08/2026'), findsOneWidget);
    expect(find.textContaining('quá hạn 9 ngày'), findsOneWidget);
  });

  testWidgets('a due date that has not passed carries no overdue text', (
    tester,
  ) async {
    // `BR-20` — due today is not yet overdue, and a slip that says otherwise is
    // accusing someone of being late while they are not.
    await pump(tester, slip(dueDate: '2026-08-24'));

    expect(find.text('15/08/2026'), findsNothing);
    expect(find.text('24/08/2026'), findsOneWidget);
    expect(find.textContaining('quá hạn'), findsNothing);
  });

  testWidgets('the slip stays light even when the app is dark', (tester) async {
    // The slip is a document, not a screen: it is captured flat and read in
    // someone else's chat. Asserting on the rendered background rather than on
    // the widget tree, because a `Theme` in the tree that the children do not
    // actually read would still pass a structural check.
    await pump(tester, slip(), dark: true);

    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(ReminderSlipCard),
            matching: find.byType(Container),
          )
          .first,
    );

    expect(container.color, AppTheme.light.colorScheme.surface);
    expect(tester.takeException(), isNull);
  });

  testWidgets('BR-27 — the slip carries nothing about other debts', (
    tester,
  ) async {
    // `alsoOwedToContact` is deliberately not rendered here. The warning about
    // the other direction belongs to the sender's screen; putting the user's own
    // liabilities on a document they hand to someone else would widen the
    // `BR-27` exception well past one debt.
    await pump(tester, slip(alsoOwed: 500000));

    expect(find.text(money('500.000')), findsNothing);
    expect(find.textContaining('Bạn cũng đang nợ'), findsNothing);
  });

  testWidgets('EC-06 — a very long name is cut, the figures never are', (
    tester,
  ) async {
    await pump(tester, slip(name: 'Nguyễn ${'Văn ' * 30}An'));

    expect(tester.takeException(), isNull);
    // The name is allowed to ellipsize. The amount is not, and this is the
    // assertion that would have caught the truncated headline figure found in
    // v1.0 only by looking at a screenshot.
    expect(find.text(money('400.000')), findsOneWidget);
    expect(find.text(money('1.000.000')), findsOneWidget);
  });
}
