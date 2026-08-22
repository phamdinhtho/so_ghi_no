import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/features/debt_entry/debt_entry_validation.dart';
import 'package:so_ghi_no/utils/number_format.dart';

/// The two rules that belong to this feature alone — **chưa chọn chiều nợ** and
/// **hạn trả trước ngày phát sinh** — plus the amount guard.
///
/// Tested here rather than only through the screen: a widget test proves the
/// button is wired to the rule, not that the rule is right, and these are the
/// branches where being wrong is silent (`AC-DEBT-01-03`, `-04`, `-08`).
void main() {
  group('validateDirection — AC-DEBT-01-03, BR-03', () {
    test('chưa chọn chiều thì CÓ lỗi, và lỗi nói rõ thiếu chiều nợ', () {
      final error = validateDirection(null);
      expect(error, isNotNull);
      expect(error, contains('chiều nợ'));
    });

    test('đã chọn lend -> không lỗi', () {
      expect(validateDirection(DebtDirection.lend), isNull);
    });

    test('đã chọn borrow -> không lỗi', () {
      // Cả hai chiều đều phải đi qua, không chỉ chiều "mặc định trong đầu"
      // người viết code.
      expect(validateDirection(DebtDirection.borrow), isNull);
    });
  });

  group('validateAmountInput — AC-DEBT-01-04, BR-02', () {
    test('rỗng -> lỗi', () {
      expect(validateAmountInput(''), isNotNull);
    });

    test('chuỗi chỉ có dấu phân cách -> lỗi, không phải 0 đ hợp lệ', () {
      // `parseAmountInput` bỏ hết ký tự không phải số, nên '...' còn lại chuỗi
      // rỗng. Nếu nó trả 0 thay vì null thì `CHECK (principal > 0)` mới là thứ
      // duy nhất chặn, và người dùng chỉ thấy một lỗi DB.
      expect(validateAmountInput('...'), isNotNull);
      expect(validateAmountInput('---'), isNotNull);
      expect(parseAmountInput('...'), isNull);
    });

    test('0 -> lỗi (EC-02)', () {
      expect(validateAmountInput('0'), isNotNull);
      expect(validateAmountInput('0'), contains('lớn hơn 0'));
    });

    test('nhiều số 0 -> vẫn là 0, vẫn lỗi', () {
      expect(validateAmountInput('000'), isNotNull);
    });

    test('1 đồng là HỢP LỆ — biên dưới, không phải một số tiền "vô lý"', () {
      expect(validateAmountInput('1'), isNull);
    });

    test('chuỗi đã phân cách nghìn vẫn hợp lệ', () {
      // Đây là dạng thật của text trong field: `_ThousandsInputFormatter` đã
      // viết lại nó rồi.
      expect(validateAmountInput('1.000.000'), isNull);
      expect(parseAmountInput('1.000.000'), 1000000);
    });

    test('15 chữ số vẫn phân giải được và hợp lệ (EC-03)', () {
      expect(amountMaxDigits, 15);

      final maxDigits = '9' * amountMaxDigits;
      expect(parseAmountInput(maxDigits), 999999999999999);
      expect(validateAmountInput(maxDigits), isNull);
      // Còn cách xa trần int 64-bit, nên không có chỗ nào tràn.
      expect(parseAmountInput(maxDigits)! < 9223372036854775807, isTrue);
      // Và vẫn định dạng lại được — nếu formatAmountInput trả '' thì field tự
      // xoá trắng những gì người dùng vừa gõ.
      expect(formatAmountInput(maxDigits).isNotEmpty, isTrue);
    });
  });

  group('validateContact', () {
    test('null -> lỗi', () => expect(validateContact(null), isNotNull));
    test('có id -> không lỗi', () => expect(validateContact(7), isNull));
  });

  group('dueDateBeforeDebtDate — AC-DEBT-01-08, EC-04, BR-11', () {
    test('hạn trả TRƯỚC ngày phát sinh -> true', () {
      expect(dueDateBeforeDebtDate('2026-08-22', '2026-08-01'), isTrue);
    });

    test('hạn trả null (không có hạn) -> false, không phải một cảnh báo', () {
      // "Không có hạn" là giá trị hợp lệ và phổ biến (`BR-11`); cảnh báo ở đây
      // sẽ nổ trên gần như mọi khoản nợ.
      expect(dueDateBeforeDebtDate('2026-08-22', null), isFalse);
    });

    test('hạn trả ĐÚNG BẰNG ngày phát sinh -> false', () {
      // Biên. `<=` ở đây sẽ cảnh báo một khoản hoàn toàn mạch lạc, và một cảnh
      // báo hay sai là cảnh báo người dùng học cách bỏ qua.
      expect(dueDateBeforeDebtDate('2026-08-22', '2026-08-22'), isFalse);
    });

    test('hạn trả sau ngày phát sinh -> false', () {
      expect(dueDateBeforeDebtDate('2026-08-22', '2026-09-30'), isFalse);
    });

    test('so sánh đúng qua ranh giới tháng và năm', () {
      // So chuỗi `yyyy-MM-dd` chỉ đúng vì format này sắp xếp được như text —
      // '2026-09-01' vs '2026-10-01' là ca lộ ra ngay nếu ai đó đổi sang
      // 'd/M/yyyy'.
      expect(dueDateBeforeDebtDate('2026-10-01', '2026-09-30'), isTrue);
      expect(dueDateBeforeDebtDate('2027-01-01', '2026-12-31'), isTrue);
      expect(dueDateBeforeDebtDate('2026-12-31', '2027-01-01'), isFalse);
    });
  });

  group('isDirty — EC-06, REQ-13', () {
    test('form vừa mở (chỉ có ngày phát sinh mặc định) -> KHÔNG dirty', () {
      // Ngày phát sinh không phải tham số của hàm, đúng như thiết kế: nó do hệ
      // thống điền, nên một form chỉ mở rồi đóng không được hỏi xác nhận.
      expect(isDirty(amountRaw: '', note: ''), isFalse);
    });

    test('chỉ chọn chiều nợ -> dirty', () {
      expect(
        isDirty(direction: DebtDirection.lend, amountRaw: '', note: ''),
        isTrue,
      );
    });

    test('chỉ chọn đối tác -> dirty', () {
      expect(isDirty(contactId: 3, amountRaw: '', note: ''), isTrue);
    });

    test('chỉ gõ số tiền -> dirty', () {
      expect(isDirty(amountRaw: '1.000.000', note: ''), isTrue);
    });

    test('số tiền chỉ có ký tự không phải số -> KHÔNG dirty', () {
      // Không có gì để mất: parse ra null nghĩa là người dùng chưa nhập số nào.
      expect(isDirty(amountRaw: '...', note: ''), isFalse);
    });

    test('chỉ đặt hạn trả -> dirty', () {
      expect(isDirty(amountRaw: '', dueDate: '2026-09-01', note: ''), isTrue);
    });

    test('chỉ gõ ghi chú -> dirty', () {
      expect(isDirty(amountRaw: '', note: 'tiền cà phê'), isTrue);
    });

    test('ghi chú chỉ có khoảng trắng -> KHÔNG dirty', () {
      expect(isDirty(amountRaw: '', note: '   '), isFalse);
    });
  });
}
