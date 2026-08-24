import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_colors.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/core/widgets/debt_status_badge.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/features/overview/overview_screen.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

/// `BF-DEBT-03` where it becomes visible: the badge, and the row on Tổng quan.
///
/// The badge assertions are mostly about **ordering** (`BR-38`). One state shows,
/// and which one is not a cosmetic choice — a settled debt showing *quá hạn* is a
/// warning about nothing left to do, and an overdue debt showing *sắp tới hạn* is
/// stale news dressed as advice.
void main() {
  Future<void> pumpBadge(
    WidgetTester tester,
    DebtStatusBadge badge, {
    bool dark = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: Scaffold(body: Center(child: badge)),
      ),
    );
  }

  group('BR-38 — chỉ MỘT trạng thái, và đúng thứ tự', () {
    testWidgets('settled beats overdue', (tester) async {
      // Settled first is the part that looks like a detail and is not (`BR-16`).
      // The previous version tested `isOverdue` first and only survived because
      // every caller passed a value `DebtCalc` had already guarded.
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.settled,
          isOverdue: true,
          daysOverdue: 5,
        ),
      );

      expect(find.text('đã tất toán'), findsOneWidget);
      expect(find.textContaining('quá hạn'), findsNothing);
    });

    testWidgets('settled beats due soon', (tester) async {
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.settled,
          isDueSoon: true,
          daysUntilDue: 2,
        ),
      );

      expect(find.text('đã tất toán'), findsOneWidget);
      expect(find.textContaining('ngày'), findsNothing);
    });

    testWidgets('overdue beats due soon', (tester) async {
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.partial,
          isOverdue: true,
          daysOverdue: 3,
          isDueSoon: true,
          daysUntilDue: 1,
        ),
      );

      expect(find.text('quá hạn 3 ngày'), findsOneWidget);
    });

    testWidgets('AC-DEBT-03-05 — due soon beats "trả một phần"', (
      tester,
    ) async {
      // The deadline is what the user has to act on, not the fact that some of
      // it has been paid.
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.partial,
          isDueSoon: true,
          daysUntilDue: 4,
        ),
      );

      expect(find.text('còn 4 ngày'), findsOneWidget);
      expect(find.text('trả một phần'), findsNothing);
    });

    testWidgets('due soon beats "chưa trả"', (tester) async {
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.open,
          isDueSoon: true,
          daysUntilDue: 6,
        ),
      );

      expect(find.text('còn 6 ngày'), findsOneWidget);
      expect(find.text('chưa trả'), findsNothing);
    });

    testWidgets('with nothing set it falls through to "chưa trả"', (
      tester,
    ) async {
      await pumpBadge(tester, const DebtStatusBadge(status: DebtStatus.open));
      expect(find.text('chưa trả'), findsOneWidget);
    });
  });

  group('nhãn sắp tới hạn', () {
    testWidgets('AC-DEBT-03-02 — 0 days reads as "đến hạn hôm nay"', (
      tester,
    ) async {
      // Not "còn 0 ngày". Zero days is arithmetic; today is a fact somebody can
      // act on this afternoon.
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.open,
          isDueSoon: true,
          daysUntilDue: 0,
        ),
      );

      expect(find.text('đến hạn hôm nay'), findsOneWidget);
    });

    testWidgets('1 day is singular', (tester) async {
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.open,
          isDueSoon: true,
          daysUntilDue: 1,
        ),
      );
      expect(find.text('còn 1 ngày'), findsOneWidget);
    });

    testWidgets('renders in the dueSoon colour, not the overdue one', (
      tester,
    ) async {
      // The point of a separate token: the two states must not be told apart by
      // shade alone (see `AppSemanticColors.dueSoon`).
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.open,
          isDueSoon: true,
          daysUntilDue: 3,
        ),
      );

      final text = tester.widget<Text>(find.text('còn 3 ngày'));
      expect(text.style?.color, AppSemanticColors.light.dueSoon);
      expect(text.style?.color, isNot(AppSemanticColors.light.overdue));
    });

    testWidgets('survives a missing day count', (tester) async {
      // Not reachable through `DebtCalc`, but a widget that crashes when a
      // caller omits one field is a widget waiting for its first careless call
      // site.
      await pumpBadge(
        tester,
        const DebtStatusBadge(status: DebtStatus.open, isDueSoon: true),
      );

      expect(find.text('sắp tới hạn'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders in dark mode too', (tester) async {
      await pumpBadge(
        tester,
        const DebtStatusBadge(
          status: DebtStatus.open,
          isDueSoon: true,
          daysUntilDue: 3,
        ),
        dark: true,
      );

      final text = tester.widget<Text>(find.text('còn 3 ngày'));
      expect(text.style?.color, AppSemanticColors.dark.dueSoon);
    });
  });

  group('Tổng quan — dòng sắp tới hạn', () {
    Future<ProviderContainer> pumpOverview(
      WidgetTester tester, {
      required int overdueCount,
      required int dueSoonCount,
      int receivable = 1000000,
    }) async {
      final container = ProviderContainer(
        overrides: [
          ledgerSummaryProvider.overrideWithValue(
            AsyncData<LedgerSummary>((
              receivable: receivable,
              payable: 0,
              net: receivable,
              overdueCount: overdueCount,
              dueSoonCount: dueSoonCount,
              debtCount: 3,
            )),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const OverviewScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('AC-DEBT-03-08 — shows the count', (tester) async {
      await pumpOverview(tester, overdueCount: 0, dueSoonCount: 2);
      expect(find.text('2 khoản sắp tới hạn'), findsOneWidget);
    });

    testWidgets('AC-DEBT-03-09 — no row at all when nothing is due soon', (
      tester,
    ) async {
      // `AF-01`. A line reading "0 khoản sắp tới hạn" spends space to say there
      // is nothing.
      await pumpOverview(tester, overdueCount: 0, dueSoonCount: 0);
      expect(find.textContaining('sắp tới hạn'), findsNothing);
    });

    testWidgets('AC-DEBT-03-10 — tapping it opens the filtered ledger', (
      tester,
    ) async {
      // The condition on being allowed to show a count at all: it has to lead
      // somewhere. This app carried a number that led nowhere for the whole of
      // v1.0.
      final container = await pumpOverview(
        tester,
        overdueCount: 0,
        dueSoonCount: 3,
      );

      await tester.tap(find.text('3 khoản sắp tới hạn'));
      await tester.pumpAndSettle();

      expect(container.read(ledgerFilterProvider), LedgerFilter.dueSoon);
      expect(container.read(selectedTabProvider), 1);
    });

    testWidgets('shows alongside the overdue row, not instead of it', (
      tester,
    ) async {
      // `EC-10` — two different states, two different jobs. Collapsing them into
      // one row would hide whichever one lost.
      await pumpOverview(tester, overdueCount: 1, dueSoonCount: 2);

      expect(find.text('1 khoản đã quá hạn'), findsOneWidget);
      expect(find.text('2 khoản sắp tới hạn'), findsOneWidget);
    });

    testWidgets('a fully settled book shows neither row', (tester) async {
      // The settled card takes over entirely — a book with nothing outstanding
      // has no deadlines to warn about.
      await pumpOverview(
        tester,
        overdueCount: 0,
        dueSoonCount: 0,
        receivable: 0,
      );

      expect(find.textContaining('sắp tới hạn'), findsNothing);
      expect(find.textContaining('quá hạn'), findsNothing);
    });
  });
}
