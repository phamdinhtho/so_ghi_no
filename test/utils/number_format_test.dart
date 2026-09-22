import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/utils/debt_calc.dart' show Van;
import 'package:so_ghi_no/utils/number_format.dart';

import '../support/money_chars.dart';

void main() {
  group('formatMoney', () {
    test('phân cách nghìn theo kiểu Việt Nam (dấu chấm)', () {
      expect(formatMoney(1250000), money('1.250.000'));
    });

    test('số 0 hiện là "0 đ", không phải chuỗi rỗng', () {
      expect(formatMoney(0), money('0'));
    });

    test('số âm dùng dấu trừ U+2212, không phải hyphen', () {
      // U+2212 rộng bằng một chữ số, nên cột số tiền có dấu vẫn thẳng hàng.
      expect(formatMoney(-200000), minusMoney('200.000'));
      expect(formatMoney(-200000), isNot(contains('-')));
    });

    test(
      'dùng non-breaking space trước ký hiệu tiền, không phải space thường',
      () {
        // Để "đ" không bao giờ bị đẩy xuống dòng riêng. Escape tường minh vì hai
        // ký tự này trông y hệt nhau trong editor.
        expect(formatMoney(1000), contains(nbsp));
        expect(formatMoney(1000), isNot(contains(' ')));
      },
    );

    test('số rất lớn vẫn đúng', () {
      expect(formatMoney(123456789012), money('123.456.789.012'));
    });
  });

  group('formatSignedMoney', () {
    test('dương có dấu +', () {
      expect(formatSignedMoney(1250000), plusMoney('1.250.000'));
    });

    test('âm có dấu trừ, không lặp dấu hai lần', () {
      expect(formatSignedMoney(-1250000), minusMoney('1.250.000'));
    });

    test('số 0 không có dấu', () {
      expect(formatSignedMoney(0), money('0'));
    });
  });

  group('formatAmountInput / parseAmountInput', () {
    test('lọc ký tự không phải số rồi nhóm lại', () {
      expect(formatAmountInput('1250000'), '1.250.000');
      expect(formatAmountInput('1.250.000'), '1.250.000');
      expect(formatAmountInput('1a2b3'), '123');
    });

    test('rỗng hoặc không có số thì trả chuỗi rỗng, không throw', () {
      // Hàm này chạy trên MỖI lần gõ, nên nó không được phép throw.
      expect(formatAmountInput(''), '');
      expect(formatAmountInput('abc'), '');
    });

    test('parse trả lại đúng số đồng', () {
      expect(parseAmountInput('1.250.000'), 1250000);
      expect(parseAmountInput('0'), 0);
    });

    test('parse chuỗi không có số trả null', () {
      expect(parseAmountInput(''), isNull);
      expect(parseAmountInput('đ'), isNull);
    });

    test('vòng tròn format -> parse giữ nguyên giá trị', () {
      for (final value in [0, 1, 999, 1000, 1250000, 987654321]) {
        expect(parseAmountInput(formatAmountInput('$value')), value);
      }
    });
  });

  group('ký hiệu tiền tệ thay thế — hàm thuần, không qua widget', () {
    // `formatMoney` nhận `currencySymbol` và phải giữ **thuần**: nó không đọc
    // provider nào. Nhóm này khoá điều đó ở tầng hàm; `MoneyText` chỉ là chỗ
    // truyền ký hiệu vào, và một widget test xanh không chứng minh được hàm
    // đúng với ký hiệu khác.
    test('đổi ký hiệu KHÔNG đổi con số (BR-04)', () {
      for (final symbol in ['đ', r'$', '€', '¥']) {
        expect(
          formatMoney(1000000, currencySymbol: symbol),
          moneyWith('1.000.000', symbol),
          reason: symbol,
        );
      }
    });

    test('non-breaking space vẫn được dùng với ký hiệu khác', () {
      expect(formatMoney(1000, currencySymbol: r'$'), contains(nbsp));
      expect(formatMoney(1000, currencySymbol: r'$'), isNot(contains(' ')));
    });

    test('số 0 vẫn hiện với ký hiệu mới, không thành chuỗi rỗng', () {
      expect(formatMoney(0, currencySymbol: '€'), moneyWith('0', '€'));
    });

    test('formatSignedMoney giữ dấu khi đổi ký hiệu', () {
      expect(
        formatSignedMoney(1250000, currencySymbol: r'$'),
        plusMoney('1.250.000', symbol: r'$'),
      );
      expect(
        formatSignedMoney(-1250000, currencySymbol: r'$'),
        minusMoney('1.250.000', symbol: r'$'),
      );
    });

    test('số âm dùng U+2212 bất kể ký hiệu', () {
      expect(formatMoney(-200000, currencySymbol: '¥'), startsWith(minus));
      expect(formatMoney(-200000, currencySymbol: '¥'), isNot(contains('-')));
    });
  });

  group('formatVan — lãi giữ 4 số thập phân (BR-54, BR-62)', () {
    test('luôn 4 chữ số thập phân, dấu phẩy, nghìn dấu chấm', () {
      expect(formatVan(const Van(12345678)), money('1.234,5678'));
      expect(formatVan(const Van(4000000000)), money('400.000,0000'));
      expect(formatVan(const Van(333333)), money('33,3333'));
    });

    test('KHÔNG cắt số 0 cuối — lãi đúng đồng vẫn hiện ,0000', () {
      expect(formatVan(const Van(30000000)), money('3.000,0000'));
      expect(formatVan(Van.zero), money('0,0000'));
    });

    test('phần thập phân dưới 1000 vạn được đệm 0 bên trái', () {
      expect(formatVan(const Van(1)), money('0,0001'));
      expect(formatVan(const Van(10001)), money('1,0001'));
      expect(formatVan(const Van(50)), money('0,0050'));
    });

    test('số âm dùng U+2212, kể cả khi chỉ là một phần đồng', () {
      expect(formatVan(const Van(-43340)), minusMoney('4,3340'));
      expect(formatVan(const Van(-1)), minusMoney('0,0001'));
      expect(formatVan(const Van(-12345678)), startsWith(minus));
      expect(formatVan(const Van(-12345678)), isNot(contains('-')));
    });

    test('đổi ký hiệu tiền', () {
      expect(
        formatVan(const Van(12345678), currencySymbol: r'$'),
        moneyWith('1.234,5678', r'$'),
      );
    });

    test('số lớn không mất chữ số (không đi qua double)', () {
      // 900 nghìn tỷ đồng và 4 số lẻ — đủ 19 chữ số, quá 2^53 của double.
      expect(
        formatVan(const Van(9000000000000000001)),
        money('900.000.000.000.000,0001'),
      );
    });
  });
}
