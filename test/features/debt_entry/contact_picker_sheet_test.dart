import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:so_ghi_no/core/theme/app_theme.dart';
import 'package:so_ghi_no/data/models/contact.dart';
import 'package:so_ghi_no/data/repositories/contact_repository.dart';
import 'package:so_ghi_no/features/debt_entry/widgets/contact_picker_sheet.dart';
import 'package:so_ghi_no/providers/app_providers.dart';

class MockContactRepository extends Mock implements ContactRepository {}

/// `ContactPickerSheet` — REQ-10 / `AF-01`.
///
/// The behaviour that matters is the quick-create path: the user is mid-way
/// through recording a debt, the person isn't in the book, and making them leave
/// the form to add a contact is where they abandon the whole entry.
void main() {
  late MockContactRepository repo;

  const anhTuan = Contact(
    id: 1,
    name: 'Anh Tuấn',
    phone: '0900000000',
    colorIndex: 2,
    createdAt: 0,
  );

  const chiHoa = Contact(id: 2, name: 'Chị Hoa', colorIndex: 3, createdAt: 0);

  setUp(() {
    repo = MockContactRepository();
  });

  void stubBook(List<Contact> book) {
    when(() => repo.getAll()).thenAnswer((_) async => book);
  }

  void stubCreate(Contact result) {
    when(
      () => repo.create(
        name: any(named: 'name'),
        phone: any(named: 'phone'),
        note: any(named: 'note'),
        colorIndex: any(named: 'colorIndex'),
      ),
    ).thenAnswer((_) async => result);
  }

  /// What the sheet completed with, and whether it has completed at all.
  Contact? picked;
  var closed = false;

  /// Builds a host with a button that opens the sheet.
  Future<void> pumpHost(WidgetTester tester) async {
    picked = null;
    closed = false;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [contactRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  picked = await ContactPickerSheet.show(context);
                  closed = true;
                },
                child: const Text('chọn'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openSheet(WidgetTester tester) async {
    await pumpHost(tester);
    await tester.tap(find.text('chọn'));
    // Let contactsProvider resolve so the list (or the empty state) is real.
    await tester.pumpAndSettle();
  }

  Contact? closedWith() {
    expect(closed, isTrue, reason: 'sheet chưa đóng');
    return picked;
  }

  Future<void> type(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
  }

  group('sổ rỗng — AC-DEBT-01-07', () {
    testWidgets(
      'hiện empty state riêng cho "chưa có ai", không phải "tìm không ra"',
      (tester) async {
        stubBook(const []);
        await openSheet(tester);

        expect(find.text('Chưa có ai trong sổ'), findsOneWidget);
        expect(
          find.text('Nhập tên vào ô trên để tạo đối tác đầu tiên.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('sổ rỗng VẪN có hàng tạo nhanh ngay khi gõ tên', (
      tester,
    ) async {
      stubBook(const []);
      await openSheet(tester);
      await type(tester, 'Chú Ba');

      // Ẩn hàng này khi sổ rỗng là bỏ mất đúng đường đi mà `AF-01` tồn tại vì
      // nó.
      expect(find.text('Tạo đối tác "Chú Ba"'), findsOneWidget);
    });
  });

  group('tạo nhanh — AF-01, REQ-10, BR-05', () {
    testWidgets('gọi add với ĐÚNG tên, chỉ tên, rồi trả Contact vừa tạo về', (
      tester,
    ) async {
      const created = Contact(
        id: 9,
        name: 'Chú Ba',
        colorIndex: 0,
        createdAt: 0,
      );
      stubBook(const []);
      stubCreate(created);

      await openSheet(tester);
      await type(tester, 'Chú Ba');
      await tester.tap(find.text('Tạo đối tác "Chú Ba"'));
      await tester.pumpAndSettle();

      // phone/note để `null`, không phải chuỗi rỗng: chuỗi rỗng trong DB trông
      // như đã điền (`BR-05`).
      verify(
        () => repo.create(
          name: 'Chú Ba',
          phone: null,
          note: null,
          colorIndex: any(named: 'colorIndex'),
        ),
      ).called(1);

      // Sheet phải trả về chính đối tác vừa tạo — `bool` thì form không có gì
      // để chọn vào trường đối tác (xem OQ-5).
      expect(closedWith(), created);
    });

    testWidgets('cắt khoảng trắng đầu/cuối của tên', (tester) async {
      const created = Contact(
        id: 9,
        name: 'Chú Ba',
        colorIndex: 0,
        createdAt: 0,
      );
      stubBook(const []);
      stubCreate(created);

      await openSheet(tester);
      await type(tester, '   Chú Ba   ');
      await tester.tap(find.text('Tạo đối tác "Chú Ba"'));
      await tester.pumpAndSettle();

      verify(
        () => repo.create(
          name: 'Chú Ba',
          phone: null,
          note: null,
          colorIndex: any(named: 'colorIndex'),
        ),
      ).called(1);
    });

    testWidgets('tạo thất bại: GIỮ sheet mở, không mất tên đã gõ', (
      tester,
    ) async {
      stubBook(const []);
      when(
        () => repo.create(
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          note: any(named: 'note'),
          colorIndex: any(named: 'colorIndex'),
        ),
      ).thenThrow(Exception('disk full'));

      await openSheet(tester);
      await type(tester, 'Chú Ba');
      await tester.tap(find.text('Tạo đối tác "Chú Ba"'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Không tạo được đối tác'), findsOneWidget);
      expect(find.byType(ContactPickerSheet), findsOneWidget);
      expect(find.text('Chú Ba'), findsOneWidget);

      // AppToast tự xoá overlay entry sau 4s — để timer đó chạy trước khi tree
      // bị tháo, nếu không framework báo pending timer.
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('sổ có người', () {
    testWidgets('chọn một hàng thì trả về đúng đối tác đó', (tester) async {
      stubBook(const [anhTuan, chiHoa]);
      await openSheet(tester);

      await tester.tap(find.text('Chị Hoa'));
      await tester.pumpAndSettle();

      expect(closedWith(), chiHoa);
    });

    testWidgets('lọc theo tên, không phân biệt hoa thường', (tester) async {
      stubBook(const [anhTuan, chiHoa]);
      await openSheet(tester);
      await type(tester, 'hoa');

      expect(find.text('Chị Hoa'), findsOneWidget);
      expect(find.text('Anh Tuấn'), findsNothing);
    });

    testWidgets(
      'tìm không ra: KHÔNG hiện empty state, chỉ còn hàng tạo nhanh',
      (tester) async {
        stubBook(const [anhTuan, chiHoa]);
        await openSheet(tester);
        await type(tester, 'Chú Ba');

        // "Không tìm thấy" và "tạo mới" ở đây là cùng một hành động; chèn thêm
        // một khối rỗng ở giữa chỉ làm chậm nó lại.
        expect(find.text('Chưa có ai trong sổ'), findsNothing);
        expect(find.text('Tạo đối tác "Chú Ba"'), findsOneWidget);
      },
    );

    testWidgets('hiện số điện thoại để phân biệt người trùng tên (BR-06)', (
      tester,
    ) async {
      const tuanHai = Contact(
        id: 3,
        name: 'Anh Tuấn',
        phone: '0911111111',
        colorIndex: 4,
        createdAt: 0,
      );
      stubBook(const [anhTuan, tuanHai]);
      await openSheet(tester);

      expect(find.text('Anh Tuấn'), findsNWidgets(2));
      expect(find.text('0900000000'), findsOneWidget);
      expect(find.text('0911111111'), findsOneWidget);
    });
  });
}
