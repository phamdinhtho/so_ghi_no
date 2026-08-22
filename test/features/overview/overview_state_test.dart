import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/features/overview/overview_state.dart';

/// These four states exist because three of them can all show **0 đ** as the
/// net balance while meaning completely different things. Getting them confused
/// tells a user with two live 5-million debts that they have nothing
/// outstanding, so each branch is pinned here rather than only through a widget.
void main() {
  group('emptyBook', () {
    test('không có khoản nợ nào', () {
      expect(
        classifyOverview(debtCount: 0, receivable: 0, payable: 0),
        OverviewState.emptyBook,
      );
    });

    test('có đối tác nhưng chưa có khoản nợ nào vẫn là sổ trống', () {
      // Danh sách đối tác không quyết định trạng thái này — chỉ số khoản nợ.
      // Thêm một người rồi chưa ghi nợ thì tổng quan vẫn phải mời ghi khoản
      // đầu tiên.
      expect(
        classifyOverview(debtCount: 0, receivable: 0, payable: 0),
        OverviewState.emptyBook,
      );
    });
  });

  group('allSettled', () {
    test('có khoản nợ, không còn gì phải thu hay phải trả', () {
      expect(
        classifyOverview(debtCount: 3, receivable: 0, payable: 0),
        OverviewState.allSettled,
      );
    });

    test('sổ có khoản TRẢ DƯ vẫn là allSettled, không phải outstanding', () {
      // Trả dư làm `remaining` của khoản đó âm, nhưng `totalReceivable` không
      // cộng số âm (BR-22) — nên hai tổng vẫn là 0 và sổ vẫn sạch.
      expect(
        classifyOverview(debtCount: 1, receivable: 0, payable: 0),
        OverviewState.allSettled,
      );
    });
  });

  group('nettedToZero — trạng thái dễ bị lẫn nhất', () {
    test('hai chiều bù nhau vừa khít', () {
      // Đây KHÔNG phải allSettled: hai khoản 5 triệu vẫn còn sống. Nếu hai
      // trạng thái này dùng chung câu chữ thì người dùng đọc thành "sạch nợ".
      expect(
        classifyOverview(debtCount: 2, receivable: 5000000, payable: 5000000),
        OverviewState.nettedToZero,
      );
    });

    test('bù nhau ở số nhỏ vẫn tính', () {
      expect(
        classifyOverview(debtCount: 2, receivable: 1000, payable: 1000),
        OverviewState.nettedToZero,
      );
    });

    test('lệch một đồng thì KHÔNG còn là bù trừ', () {
      expect(
        classifyOverview(debtCount: 2, receivable: 5000001, payable: 5000000),
        OverviewState.outstanding,
      );
    });
  });

  group('outstanding', () {
    test('chỉ có phải thu — sổ một chiều', () {
      expect(
        classifyOverview(debtCount: 1, receivable: 1000000, payable: 0),
        OverviewState.outstanding,
      );
    });

    test('chỉ có phải trả', () {
      expect(
        classifyOverview(debtCount: 1, receivable: 0, payable: 400000),
        OverviewState.outstanding,
      );
    });

    test('cả hai chiều, lệch nhau', () {
      expect(
        classifyOverview(debtCount: 4, receivable: 1000000, payable: 400000),
        OverviewState.outstanding,
      );
    });
  });

  test('bốn trạng thái loại trừ nhau — mỗi bộ số ra đúng một kết quả', () {
    // Thứ tự nhánh trong `classifyOverview` là thứ tự ưu tiên, nên bảng này
    // cũng là tài liệu về thứ tự đó.
    final cases = <(int, int, int, OverviewState)>[
      (0, 0, 0, OverviewState.emptyBook),
      (5, 0, 0, OverviewState.allSettled),
      (2, 100, 100, OverviewState.nettedToZero),
      (2, 100, 0, OverviewState.outstanding),
    ];
    for (final (debtCount, receivable, payable, expected) in cases) {
      expect(
        classifyOverview(
          debtCount: debtCount,
          receivable: receivable,
          payable: payable,
        ),
        expected,
        reason: 'debtCount=$debtCount r=$receivable p=$payable',
      );
    }
  });
}
