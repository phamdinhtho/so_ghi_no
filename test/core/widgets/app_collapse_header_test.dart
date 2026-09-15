import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/core/theme/app_icons.dart';
import 'package:so_ghi_no/core/theme/app_spacing.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/core/widgets/app_collapse_header.dart';

/// `AppCollapseHeader` — the counted row of `BF-OVW-05` (`REQ-3.1`, `REQ-4`).
void main() {
  Future<void> pump(
    WidgetTester tester, {
    required bool expanded,
    required VoidCallback onToggle,
    bool dark = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: Scaffold(
          body: AppCollapseHeader(
            label: 'Đã sạch nợ · 3 người',
            expanded: expanded,
            onToggle: onToggle,
          ),
        ),
      ),
    );
  }

  testWidgets('hiện đúng câu có đếm mà màn truyền vào', (tester) async {
    await pump(tester, expanded: false, onToggle: () {});
    expect(find.text('Đã sạch nợ · 3 người'), findsOneWidget);
  });

  testWidgets(
    'REQ-4 — chạm vào CHỮ (không phải mũi tên) cũng gọi onToggle đúng một lần',
    (tester) async {
      var taps = 0;
      await pump(tester, expanded: false, onToggle: () => taps += 1);

      await tester.tap(find.text('Đã sạch nợ · 3 người'));
      expect(taps, 1);
    },
  );

  testWidgets('mũi tên đổi theo trạng thái mở', (tester) async {
    await pump(tester, expanded: false, onToggle: () {});
    expect(find.byIcon(AppIcons.chevronRight), findsOneWidget);
    expect(find.byIcon(AppIcons.dropdown), findsNothing);

    await pump(tester, expanded: true, onToggle: () {});
    expect(find.byIcon(AppIcons.dropdown), findsOneWidget);
    expect(find.byIcon(AppIcons.chevronRight), findsNothing);
  });

  testWidgets('vùng chạm cao ít nhất minTapTarget', (tester) async {
    await pump(tester, expanded: false, onToggle: () {});
    final size = tester.getSize(find.byType(InkWell));
    expect(size.height, greaterThanOrEqualTo(AppSpacing.minTapTarget));
  });

  testWidgets('semantics: là nút, báo trạng thái mở, và CÓ hành động chạm — '
      'excludeSemantics không được nuốt mất nó', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await pump(tester, expanded: false, onToggle: () => taps += 1);

    final node = find.bySemanticsLabel('Đã sạch nợ · 3 người');
    expect(
      tester.getSemantics(node),
      isSemantics(
        label: 'Đã sạch nợ · 3 người',
        isButton: true,
        hasExpandedState: true,
        isExpanded: false,
        hasTapAction: true,
      ),
    );

    // What TalkBack's double-tap does.
    tester.semantics.tap(find.semantics.byLabel('Đã sạch nợ · 3 người'));
    expect(taps, 1);

    await pump(tester, expanded: true, onToggle: () {});
    expect(
      tester.getSemantics(find.bySemanticsLabel('Đã sạch nợ · 3 người')),
      isSemantics(isExpanded: true),
    );
    handle.dispose();
  });

  testWidgets('dark mode dựng được với AppTheme thật', (tester) async {
    await pump(tester, expanded: true, onToggle: () {}, dark: true);
    expect(find.text('Đã sạch nợ · 3 người'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
