import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/features/contacts/widgets/contact_form_sheet.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

void main() {
  late MockContactRepository repo;

  const existing = Contact(
    id: 1,
    name: 'Anh Tuấn',
    phone: '0900000000',
    note: 'bạn cùng lớp',
    colorIndex: 2,
    createdAt: 0,
  );

  setUpAll(() {
    // mocktail needs a concrete instance before `any()` may stand in for a
    // non-nullable custom type. It is only passed around, never inspected.
    registerFallbackValue(
      const Contact(id: 0, name: '', colorIndex: 0, createdAt: 0),
    );
  });

  setUp(() {
    repo = MockContactRepository();
    when(() => repo.getAll()).thenAnswer((_) async => [existing]);
  });

  Future<void> pump(WidgetTester tester, {Contact? initial}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [contactRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: ContactFormSheet(initial: initial)),
        ),
      ),
    );
    // Let contactsProvider resolve so the duplicate-name check has data.
    await tester.pumpAndSettle();
  }

  group('thêm mới', () {
    testWidgets('chỉ cần tên là lưu được (AC-CT-01-01)', (tester) async {
      when(
        () => repo.create(
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          note: any(named: 'note'),
          colorIndex: any(named: 'colorIndex'),
        ),
      ).thenAnswer(
        (_) async =>
            const Contact(id: 2, name: 'B', colorIndex: 1, createdAt: 0),
      );

      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'Chị Hoa');
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();

      // phone/note để trống phải thành null, không phải chuỗi rỗng — chuỗi rỗng
      // trong DB là dữ liệu rác trông như đã điền.
      verify(
        () => repo.create(
          name: 'Chị Hoa',
          phone: null,
          note: null,
          colorIndex: any(named: 'colorIndex'),
        ),
      ).called(1);
    });

    testWidgets('tên chỉ khoảng trắng bị chặn, lỗi hiện INLINE (AC-CT-01-03)', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, '    ');
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();

      // Inline trên field, không phải toast: người dùng đang nhìn vào ô nhập.
      expect(find.text('Tên là bắt buộc'), findsOneWidget);
      verifyNever(
        () => repo.create(
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          note: any(named: 'note'),
          colorIndex: any(named: 'colorIndex'),
        ),
      );
    });

    testWidgets('cắt khoảng trắng đầu/cuối trước khi lưu', (tester) async {
      when(
        () => repo.create(
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          note: any(named: 'note'),
          colorIndex: any(named: 'colorIndex'),
        ),
      ).thenAnswer(
        (_) async =>
            const Contact(id: 2, name: 'B', colorIndex: 1, createdAt: 0),
      );

      await pump(tester);
      await tester.enterText(find.byType(TextField).first, '  Chị Hoa  ');
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();

      verify(
        () => repo.create(
          name: 'Chị Hoa',
          phone: null,
          note: null,
          colorIndex: any(named: 'colorIndex'),
        ),
      ).called(1);
    });

    testWidgets('trùng tên: cảnh báo MỀM, vẫn lưu được (AC-CT-01-02)', (
      tester,
    ) async {
      when(
        () => repo.create(
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          note: any(named: 'note'),
          colorIndex: any(named: 'colorIndex'),
        ),
      ).thenAnswer(
        (_) async =>
            const Contact(id: 2, name: 'Anh Tuấn', colorIndex: 1, createdAt: 0),
      );

      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'Anh Tuấn');
      await tester.pumpAndSettle();

      expect(find.text('Trong sổ đã có người tên này'), findsOneWidget);
      // Cảnh báo, không chặn: hai người cùng tên là chuyện thật (BR-06).
      expect(find.text('Tên là bắt buộc'), findsNothing);

      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();
      verify(
        () => repo.create(
          name: 'Anh Tuấn',
          phone: null,
          note: null,
          colorIndex: any(named: 'colorIndex'),
        ),
      ).called(1);
    });

    testWidgets('trùng tên không phân biệt hoa thường', (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'anh tuấn');
      await tester.pumpAndSettle();

      expect(find.text('Trong sổ đã có người tên này'), findsOneWidget);
    });
  });

  group('sửa', () {
    testWidgets('điền sẵn giá trị hiện tại', (tester) async {
      await pump(tester, initial: existing);

      expect(find.text('Sửa đối tác'), findsOneWidget);
      expect(find.text('Anh Tuấn'), findsOneWidget);
      expect(find.text('0900000000'), findsOneWidget);
      expect(find.text('bạn cùng lớp'), findsOneWidget);
    });

    testWidgets('không tự cảnh báo trùng tên với CHÍNH NÓ', (tester) async {
      // Sửa một đối tác mà không đổi tên thì không được báo "đã có người tên
      // này" — nó đang so với chính bản ghi đang sửa.
      await pump(tester, initial: existing);
      expect(find.text('Trong sổ đã có người tên này'), findsNothing);
    });

    testWidgets('gọi edit, không gọi create', (tester) async {
      when(() => repo.update(any())).thenAnswer((_) async {});

      await pump(tester, initial: existing);
      await tester.enterText(find.byType(TextField).first, 'Anh Tuấn B');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      verify(() => repo.update(any())).called(1);
      verifyNever(
        () => repo.create(
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          note: any(named: 'note'),
          colorIndex: any(named: 'colorIndex'),
        ),
      );
    });
  });

  group('lỗi ghi', () {
    testWidgets('thất bại thì GIỮ sheet mở, không mất dữ liệu đã điền', (
      tester,
    ) async {
      when(
        () => repo.create(
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          note: any(named: 'note'),
          colorIndex: any(named: 'colorIndex'),
        ),
      ).thenThrow(Exception('disk full'));

      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'Chị Hoa');
      await tester.tap(find.text('Thêm'));
      await tester.pumpAndSettle();

      // Đóng sheet khi lỗi là xoá trắng những gì người dùng vừa gõ — tệ hơn
      // chính cái lỗi.
      expect(find.textContaining('Không lưu được'), findsOneWidget);
      expect(find.byType(ContactFormSheet), findsOneWidget);
      expect(find.text('Chị Hoa'), findsOneWidget);

      // AppToast removes its overlay entry on a 4s delay. Let that timer fire
      // before the test ends, otherwise the framework fails on a pending timer
      // after the tree is torn down. In the app the Overlay outlives the sheet,
      // so the entry is removed normally — this is a test-teardown concern only.
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
