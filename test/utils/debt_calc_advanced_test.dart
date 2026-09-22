import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// `BF-DEBT-04` lát 2 — lãi kép, lãi quá hạn suất riêng, mốc *từ hạn trả*.
///
/// Như `debt_calc_interest_test.dart`, số kỳ vọng được tính **tay**: 20.000.000 ×
/// 2% = 400.000 là phép nhân bấm được bằng máy tính bỏ túi. Đơn vị `Van` =
/// 0,0001 đồng nên 400.000đ = `4_000_000_000` vạn.
///
/// Lưới an toàn của cả file là `debt_calc_interest_*_test.dart`: vòng lặp sự kiện
/// thay thế vòng lặp lát 1 mà **không đổi một con số nào** của lát đó — hai file
/// ấy vẫn xanh không sửa, còn file này chỉ thêm những gì lát 2 mới có.
void main() {
  // 2%/tháng giảm dần; 5%/tháng là lãi quá hạn ở các test cần nó.
  const base = InterestTerms(
    ratePpm: 20000,
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );
  final compound = base.copyWith(compound: true);

  Debt debt({
    int id = 1,
    int principal = 20000000,
    String date = '2026-01-01',
    String? dueDate,
    InterestTerms? interest = base,
    DebtDirection direction = DebtDirection.lend,
  }) => Debt(
    id: id,
    contactId: 1,
    direction: direction,
    principal: principal,
    date: date,
    dueDate: dueDate,
    createdAt: 1,
    interest: interest,
  );

  var nextId = 100;
  Payment pay(int amount, String date, {int debtId = 1}) => Payment(
    id: nextId++,
    debtId: debtId,
    amount: amount,
    date: date,
    createdAt: nextId,
  );

  DateTime d(String s) => DateTime.parse(s);

  /// Đồng → vạn, để so sánh chính xác đến 4 số thập phân mà không viết 10 chữ số.
  int van(int dong) => dong * Van.perDong;

  InterestBalance at(
    Debt debt,
    String today, [
    List<Payment> payments = const [],
  ]) => DebtCalc.interestBalance(debt, payments, d(today));

  group('lãi kép — nhập gốc theo tháng tròn (AC-24, BR-65)', () {
    test(
      '3 tháng tròn = G × ((1+r)³ − 1) = 1.224.160đ, không phải 1.200.000đ',
      () {
        // Tháng 1: 20.000.000 × 2% = 400.000 → gốc tính lãi 20.400.000
        // Tháng 2: 20.400.000 × 2% = 408.000 → gốc tính lãi 20.808.000
        // Tháng 3: 20.808.000 × 2% = 416.160
        final result = at(debt(interest: compound), '2026-04-01');

        expect(result.interest.units, van(1224160));
        expect(result.principal.units, van(20000000), reason: 'gốc không đổi');
        expect(result.interestPaid.units, 0);
        expect(result.dueRounded, 21224160);
      },
    );

    test('cùng số liệu không kép ra nhỏ hơn: 3 × 400.000 = 1.200.000đ', () {
      expect(at(debt(), '2026-04-01').interest.units, van(1200000));
    });

    test(
      'kép và không kép giống nhau trong tháng đầu (chưa có gì để nhập)',
      () {
        for (final today in ['2026-01-01', '2026-01-16', '2026-01-31']) {
          expect(
            at(debt(interest: compound), today).interest.units,
            at(debt(), today).interest.units,
            reason: today,
          );
        }
      },
    );

    test('tháng lẻ: tháng tròn nhập gốc, ngày lẻ tính trên gốc đã nhập '
        '(45 ngày = 400.000 + 15/30 × 20.400.000 × 2%)', () {
      // 2026-02-16 là 45 ngày sau 2026-01-01 (30/360): một tháng + 15 ngày.
      expect(
        at(debt(interest: compound), '2026-02-16').interest.units,
        van(400000 + 204000),
      );
    });

    test('ranh giới đúng vào ngày tròn tháng: tháng vừa đủ đã nhập gốc, '
        'tháng kế vẫn chưa có gì', () {
      final one = at(debt(interest: compound), '2026-02-01');
      final oneMore = at(debt(interest: compound), '2026-02-02');

      expect(one.interest.units, van(400000));
      // 1 ngày trên 20.400.000: 20.400.000 × 2% ÷ 30 = 13.600 đúng.
      expect(oneMore.interest.units, van(400000 + 13600));
    });

    test(
      'mốc tháng đếm theo 30/360, không theo lịch: 31/01 → 28/02 là một tháng',
      () {
        final result = at(
          debt(date: '2026-01-31', interest: compound),
          '2026-02-28',
        );
        expect(result.interest.units, van(400000));
      },
    );

    test(
      'lãi kép không đổi với hướng nợ (chiều nằm ở thuộc tính riêng, BR-03)',
      () {
        final lend = at(debt(interest: compound), '2026-04-01');
        final borrow = at(
          debt(interest: compound, direction: DebtDirection.borrow),
          '2026-04-01',
        );
        expect(borrow.interest.units, lend.interest.units);
        expect(borrow.dueRounded, lend.dueRounded);
      },
    );

    test('lãi suất theo năm: 24%/năm = 2%/tháng cho cùng kết quả kép', () {
      final yearly = compound.copyWith(
        ratePpm: 240000,
        rateUnit: InterestRateUnit.year,
      );
      expect(
        at(debt(interest: yearly), '2026-04-01').interest.units,
        van(1224160),
      );
    });

    test('số lẻ vạn giữ nguyên, không tròn từng tháng (BR-62)', () {
      // 1.000.001đ × 2,78%: tháng 1 = 27.800,0278đ; tháng 2 tính trên
      // 1.027.801,0278đ chứ không phải trên số đã tròn về đồng.
      final terms = compound.copyWith(ratePpm: 27800);
      final result = at(
        debt(principal: 1000001, interest: terms),
        '2026-03-01',
      );

      // 1.000.001đ = 10_000_010_000 vạn; × 27800 ÷ 1_000_000 = 278_000_278 vạn.
      const monthOne = 10000010000 * 27800 ~/ 1000000;
      const monthTwo = (10000010000 + monthOne) * 27800 ~/ 1000000;
      expect(result.interest.units, monthOne + monthTwo);
      expect(
        result.interest.units % Van.perDong,
        isNot(0),
        reason: 'còn lẻ dưới đồng — không bị làm tròn giữa chừng',
      );
    });
  });

  group('lãi kép — trả một phần: lãi trước, gốc sau (AC-53, BR-56, BR-65)', () {
    test('trả vừa lãi đã nhập gốc + lãi chưa nhập: gốc không đổi', () {
      // Ngày 45: đã nhập 400.000, chưa nhập 204.000. Trả 604.000 hết cả hai.
      final result = at(debt(interest: compound), '2026-02-16', [
        pay(604000, '2026-02-16'),
      ]);

      expect(result.interest.units, 0);
      expect(result.interestPaid.units, van(604000));
      expect(result.principal.units, van(20000000));
    });

    test('phần đã trả KHÔNG nhập gốc nữa: tháng sau tính trên gốc nhỏ hơn', () {
      // Ngày 45: C = 400.000, U = 204.000. Trả 500.000 → C hết, U còn 104.000.
      // Ngày 45 → 60: 15 ngày × 20.000.000 × 2% ÷ 30 = 200.000 (gốc KHÔNG phải
      // 20.400.000 — 400.000 đó đã trả rồi) → U = 304.000, tới ngày 60 nhập gốc.
      final result = at(debt(interest: compound), '2026-03-01', [
        pay(500000, '2026-02-16'),
      ]);

      expect(result.interest.units, van(304000));
      expect(result.interestPaid.units, van(500000));
      expect(result.principal.units, van(20000000));
    });

    test('thứ tự C → U → P: trả dư lãi thì phần thừa xuống gốc', () {
      // Ngày 45: C = 400.000, U = 204.000 (= 604.000). Trả 1.000.000 → lãi hết,
      // 396.000 xuống gốc → 19.604.000.
      final result = at(debt(interest: compound), '2026-02-16', [
        pay(1000000, '2026-02-16'),
      ]);

      expect(result.interest.units, 0);
      expect(result.interestPaid.units, van(604000));
      expect(result.principal.units, van(19604000));
    });

    test('gốc nhỏ đi thì lãi kép các tháng sau cũng tính trên gốc nhỏ hơn', () {
      // Sau khi gốc còn 19.604.000 (trả ngày 45), 15 ngày tới ngày 60:
      // 19.604.000 × 2% × 15/30 = 196.040, rồi nhập gốc.
      final result = at(debt(interest: compound), '2026-03-01', [
        pay(1000000, '2026-02-16'),
      ]);

      expect(result.principal.units, van(19604000));
      expect(result.interest.units, van(196040));
    });

    test('trả thiếu: lấy từ lãi đã nhập gốc trước (cũ nhất trước), '
        'lãi chưa nhập giữ nguyên', () {
      // Trả 300.000 ngày 45: lấy từ C (400.000) → C còn 100.000, U giữ 204.000.
      final result = at(debt(interest: compound), '2026-02-16', [
        pay(300000, '2026-02-16'),
      ]);

      expect(result.interest.units, van(100000 + 204000));
      expect(result.interestPaid.units, van(300000));
    });

    test(
      'trả đúng lúc nhập gốc (ngày 30): thứ tự thời gian, trả sau khi đã nhập',
      () {
        // Tới ngày 30 là 400.000 đã nhập (advance chạy trước lần trả). Trả 400.000
        // → sạch lãi, tháng 2 lại tính trên 20.000.000.
        final result = at(debt(interest: compound), '2026-03-01', [
          pay(400000, '2026-02-01'),
        ]);

        expect(result.interest.units, van(400000));
        expect(result.interestPaid.units, van(400000));
      },
    );

    test('trả dư có kép: gốc ÂM, không kẹp về 0, và lãi dừng chạy (BR-15)', () {
      // Ngày 30: C = 400.000. Trả 25.000.000 → 400.000 lãi + 24.600.000 gốc
      // → gốc = 20.000.000 − 24.600.000 = −4.600.000.
      final result = at(debt(interest: compound), '2026-06-01', [
        pay(25000000, '2026-02-01'),
      ]);

      expect(result.principal.units, van(-4600000));
      expect(result.interest.units, 0, reason: 'lãi dừng từ khi gốc ≤ 0');
      expect(result.dueRounded, -4600000);
    });

    test('trả hết đúng: gốc 0, lãi 0, và các tháng sau không sinh lãi', () {
      final result = at(debt(interest: compound), '2026-06-01', [
        pay(20400000, '2026-02-01'),
      ]);

      expect(result.principal.units, 0);
      expect(result.interest.units, 0);
      expect(result.dueRounded, 0);
    });

    test('nhiều lần trả qua nhiều tháng khớp tính tay', () {
      // Tháng 1: 400.000 nhập gốc. Ngày 30: trả 400.000 → C = 0.
      // Tháng 2 (30→60): 20.000.000 × 2% = 400.000 nhập gốc. Ngày 60: trả 1.000.000
      //   → 400.000 lãi + 600.000 gốc → P = 19.400.000.
      // Tháng 3 (60→90): 19.400.000 × 2% = 388.000.
      final result = at(debt(interest: compound), '2026-04-01', [
        pay(400000, '2026-02-01'),
        pay(1000000, '2026-03-01'),
      ]);

      expect(result.principal.units, van(19400000));
      expect(result.interest.units, van(388000));
      expect(result.interestPaid.units, van(800000));
    });
  });

  group('lãi quá hạn suất riêng (AC-25, BR-66)', () {
    // Hạn trả ngày 30 (01/02/2026); trong hạn 2%, quá hạn 5%.
    final overdue = base.copyWith(
      overdueRatePpm: 50000,
      overdueRateUnit: InterestRateUnit.month,
    );
    Debt withDue({
      InterestTerms? interest,
      String due = '2026-02-01',
      DebtDirection direction = DebtDirection.lend,
    }) =>
        debt(interest: interest ?? overdue, dueDate: due, direction: direction);

    test(
      'tới hết ngày hạn tính theo lãi trong hạn, như không có lãi quá hạn',
      () {
        for (final today in ['2026-01-16', '2026-01-31', '2026-02-01']) {
          expect(
            at(withDue(), today).interest.units,
            at(withDue(interest: base), today).interest.units,
            reason: today,
          );
        }
        expect(at(withDue(), '2026-02-01').interest.units, van(400000));
      },
    );

    test(
      'ranh giới: đến hạn HÔM NAY chưa quá hạn — hôm sau mới tính lãi quá hạn '
      '(BR-20)',
      () {
        // Ngày hạn: 400.000 (30 ngày × 2%).
        expect(at(withDue(), '2026-02-01').interest.units, van(400000));
        // Hôm sau: thêm đúng 1 ngày theo 5%: 20.000.000 × 5% ÷ 30 = 33.333,3333.
        expect(
          at(withDue(), '2026-02-02').interest.units,
          van(400000) + 333333333,
        );
      },
    );

    test('n ngày quá hạn ⇒ n ngày lãi quá hạn (10 ngày = 333.333,3333)', () {
      // 20.000.000 × 5% × 10/30 = 333.333,3333 — cắt, không làm tròn.
      final result = at(withDue(), '2026-02-11');
      expect(result.interest.units, van(400000) + 3333333333);
    });

    test(
      'quá hạn cả tháng: 30 ngày × 5% = 1.000.000, cộng 400.000 trong hạn',
      () {
        expect(at(withDue(), '2026-03-01').interest.units, van(1400000));
      },
    );

    test(
      'lãi quá hạn nhỏ hơn lãi trong hạn cũng đúng (không mặc định lớn hơn)',
      () {
        final lower = base.copyWith(
          overdueRatePpm: 10000,
          overdueRateUnit: InterestRateUnit.month,
        );
        // 30 ngày × 2% + 30 ngày × 1% = 400.000 + 200.000.
        expect(
          at(withDue(interest: lower), '2026-03-01').interest.units,
          van(600000),
        );
      },
    );

    test('lãi quá hạn theo năm: 60%/năm = 5%/tháng', () {
      final yearly = base.copyWith(
        overdueRatePpm: 600000,
        overdueRateUnit: InterestRateUnit.year,
      );
      expect(
        at(withDue(interest: yearly), '2026-03-01').interest.units,
        van(1400000),
      );
    });

    test('để trống lãi quá hạn thì cả hai đoạn theo lãi trong hạn (AC-25)', () {
      expect(
        at(withDue(interest: base), '2026-03-01').interest.units,
        van(800000),
      );
    });

    test('có lãi quá hạn mà khoản KHÔNG có hạn trả: không có ranh giới, '
        'toàn bộ theo lãi trong hạn', () {
      final noDue = debt(interest: overdue);
      expect(at(noDue, '2026-03-01').interest.units, van(800000));
    });

    test('cả hai chiều cho cùng số (chiều không phải dấu của tiền)', () {
      final lend = at(withDue(), '2026-03-01');
      final borrow = at(withDue(direction: DebtDirection.borrow), '2026-03-01');
      expect(borrow.interest.units, lend.interest.units);
      expect(borrow.dueRounded, lend.dueRounded);
    });

    test('trả một phần giữa hai đoạn: đoạn sau tính trên gốc còn lại', () {
      // Ngày 30 (hạn): lãi 400.000. Trả 1.400.000 ngày hạn → 400.000 lãi
      // + 1.000.000 gốc → P = 19.000.000. 30 ngày quá hạn: 19.000.000 × 5% = 950.000.
      final result = at(withDue(), '2026-03-01', [pay(1400000, '2026-02-01')]);

      expect(result.principal.units, van(19000000));
      expect(result.interest.units, van(950000));
    });

    test('trả trước hạn rồi quá hạn: đoạn trong hạn theo gốc đã giảm, quá hạn '
        'theo gốc đã giảm ở suất mới', () {
      // Ngày 15: lãi 200.000. Trả 5.200.000 → 200.000 lãi + 5.000.000 gốc → 15.000.000.
      // 15 → 30 (trong hạn): 15.000.000 × 2% × 15/30 = 150.000.
      // 30 → 60 (quá hạn): 15.000.000 × 5% = 750.000.
      final result = at(withDue(), '2026-03-01', [pay(5200000, '2026-01-16')]);

      expect(result.principal.units, van(15000000));
      expect(result.interest.units, van(150000 + 750000));
    });

    test('trả dư khi đã quá hạn: gốc âm, và lãi quá hạn dừng luôn', () {
      final result = at(withDue(), '2026-06-01', [pay(21000000, '2026-02-11')]);
      // Ngày 40: 400.000 (trong hạn) + 333.333,3333 (10 ngày quá hạn) lãi;
      // trả 21.000.000 → lãi hết, gốc = 20.000.000 − (21.000.000 − lãi).
      final interest = van(400000) + 3333333333;
      expect(result.interest.units, 0);
      expect(
        result.principal.units,
        van(20000000) - (van(21000000) - interest),
      );
      expect(result.principal.units, lessThan(0));
    });

    test('kết hợp kép + quá hạn, hạn rơi GIỮA tháng: cắt đoạn ở ngày hạn, '
        'nhập gốc ở cuối tháng', () {
      // Hạn 16/01 (ngày 15). Tháng 1: 0→15 ở 2% = 200.000; 15→30 ở 5% =
      // 20.000.000 × 5% × 15/30 = 500.000 → nhập gốc 700.000.
      // Tháng 2 (30→60) ở 5%: 20.700.000 × 5% = 1.035.000 → tổng 1.735.000.
      final terms = compound.copyWith(
        overdueRatePpm: 50000,
        overdueRateUnit: InterestRateUnit.month,
      );
      final result = at(
        debt(interest: terms, dueDate: '2026-01-16'),
        '2026-03-01',
      );

      expect(result.interest.units, van(1735000));
    });

    test('kết hợp kép + quá hạn, hạn trùng ranh giới tháng', () {
      // Hạn 01/02 (ngày 30). Tháng 1 ở 2% = 400.000. Tháng 2 ở 5% trên 20.400.000
      // = 1.020.000 → 1.420.000.
      final terms = compound.copyWith(
        overdueRatePpm: 50000,
        overdueRateUnit: InterestRateUnit.month,
      );
      final result = at(
        debt(interest: terms, dueDate: '2026-02-01'),
        '2026-03-01',
      );

      expect(result.interest.units, van(1420000));
    });
  });

  group('mốc lãi từ hạn trả (AC-07, BR-59)', () {
    final fromDue = base.copyWith(startsFrom: InterestStart.dueDate);
    Debt withDue({InterestTerms? interest, String due = '2026-04-01'}) =>
        debt(interest: interest ?? fromDue, dueDate: due);

    test('lãi = 0 tới hết ngày hạn, kể cả khi hạn ở rất xa (AC-07)', () {
      for (final today in [
        '2026-01-01',
        '2026-02-16',
        '2026-03-31',
        '2026-04-01',
      ]) {
        expect(at(withDue(), today).interest.units, 0, reason: today);
      }
    });

    test('từ ngày sau hạn lãi chạy đủ n ngày (AC-07)', () {
      // 20.000.000 × 2% ÷ 30 = 13.333,3333 mỗi ngày.
      const perDay = 133333333; // vạn, cắt: 13.333,3333đ
      expect(at(withDue(), '2026-04-02').interest.units, perDay);
      // Tròn 30 ngày = đúng một tháng, không bị cộng dồn sai số cắt.
      expect(at(withDue(), '2026-05-01').interest.units, van(400000));
      expect(at(withDue(), '2026-07-01').interest.units, van(1200000));
    });

    test('trả TRƯỚC hạn: trừ thẳng vào gốc, không có lãi để trả', () {
      final result = at(withDue(), '2026-04-01', [pay(5000000, '2026-02-01')]);

      expect(result.principal.units, van(15000000));
      expect(result.interest.units, 0);
      expect(result.interestPaid.units, 0);
    });

    test('trả trước hạn rồi lãi chạy sau hạn trên gốc đã giảm', () {
      // Sau hạn 30 ngày: 15.000.000 × 2% = 300.000.
      final result = at(withDue(), '2026-05-01', [pay(5000000, '2026-02-01')]);

      expect(result.principal.units, van(15000000));
      expect(result.interest.units, van(300000));
    });

    test('trả đúng ngày hạn: vẫn là trước hạn, chưa có lãi nào để trả', () {
      final result = at(withDue(), '2026-05-01', [pay(5000000, '2026-04-01')]);

      expect(result.principal.units, van(15000000));
      expect(result.interestPaid.units, 0);
      expect(result.interest.units, van(300000));
    });

    test('trả sau hạn: lãi trước, gốc sau như mọi khoản có lãi', () {
      // Ngày 30 sau hạn: 400.000. Trả 1.400.000 → lãi hết + 1.000.000 gốc.
      final result = at(withDue(), '2026-05-01', [pay(1400000, '2026-05-01')]);

      expect(result.interestPaid.units, van(400000));
      expect(result.principal.units, van(19000000));
      expect(result.interest.units, 0);
    });

    test('trả dư trước hạn: gốc âm và lãi không bao giờ chạy', () {
      final result = at(withDue(), '2026-12-01', [pay(25000000, '2026-02-01')]);

      expect(result.principal.units, van(-5000000));
      expect(result.interest.units, 0);
      expect(result.dueRounded, -5000000);
    });

    test(
      'kép + từ hạn trả: các tháng đếm từ ngày hạn, không từ ngày phát sinh',
      () {
        final terms = compound.copyWith(startsFrom: InterestStart.dueDate);
        // 3 tháng tròn sau hạn 01/04 = 01/07: 1.224.160 (như AC-24).
        final result = at(withDue(interest: terms), '2026-07-01');

        expect(result.interest.units, van(1224160));
        // Trước 3 tháng đó thì chưa đủ.
        expect(
          at(withDue(interest: terms), '2026-06-01').interest.units,
          van(808000),
        ); // 20.000.000 × 2% + 20.400.000 × 2%
      },
    );

    test('cả hai chiều cho cùng số', () {
      final lend = at(withDue(), '2026-05-01');
      final borrow = at(
        debt(
          interest: fromDue,
          dueDate: '2026-04-01',
          direction: DebtDirection.borrow,
        ),
        '2026-05-01',
      );
      expect(borrow.interest.units, lend.interest.units);
    });

    test('THIẾU hạn trả thì báo lỗi to, không đoán một ngày để tính', () {
      expect(() => at(debt(interest: fromDue), '2026-05-01'), throwsStateError);
    });

    test('thiếu hạn trả với mốc từ ngày phát sinh thì vẫn bình thường', () {
      expect(at(debt(), '2026-02-01').interest.units, van(400000));
    });
  });

  group('kết quả qua remaining / status (tất toán xét trên số đã tròn)', () {
    test('kép: trả 20.000.000 vào lãi trước (1.224.160) rồi gốc — vẫn còn nợ, '
        'chưa tất toán', () {
      final debtC = debt(interest: compound);
      final payments = [pay(20000000, '2026-04-01')];
      final today = d('2026-04-01');

      // Lãi 1.224.160 hết trước, 18.775.840 xuống gốc → còn gốc 1.224.160.
      expect(DebtCalc.remaining(debtC, payments, today: today), 1224160);
      expect(
        DebtCalc.status(debtC, payments, today: today),
        DebtStatus.partial,
      );
    });

    test('kép: trả nốt cả lãi thì tất toán', () {
      final debtC = debt(interest: compound);
      final payments = [pay(21224160, '2026-04-01')];
      final today = d('2026-04-01');

      expect(DebtCalc.remaining(debtC, payments, today: today), 0);
      expect(
        DebtCalc.status(debtC, payments, today: today),
        DebtStatus.settled,
      );
    });

    test('quá hạn suất riêng đi qua figures như mọi khoản có lãi', () {
      final terms = base.copyWith(
        overdueRatePpm: 50000,
        overdueRateUnit: InterestRateUnit.month,
      );
      final due = debt(interest: terms, dueDate: '2026-02-01');

      // remaining = gốc + lãi: 20.000.000 + 400.000 (trong hạn) + 1.000.000 (quá hạn).
      expect(
        DebtCalc.remaining(due, const [], today: d('2026-03-01')),
        21400000,
      );
    });

    test(
      'không có lãi thì không đọc today, y như trước lát 2 (không hồi quy)',
      () {
        final plain = debt(interest: null);
        expect(
          DebtCalc.remaining(plain, [pay(5000000, '2026-02-01')]),
          15000000,
        );
      },
    );
  });

  group(
    'DebtCalc.projectedInterest khớp interestBalance của khoản thật (REQ-7)',
    () {
      void expectSame({
        required InterestTerms terms,
        required String date,
        String? dueDate,
        required String to,
        int principal = 20000000,
      }) {
        final real = DebtCalc.interestBalance(
          debt(
            principal: principal,
            date: date,
            dueDate: dueDate,
            interest: terms,
          ),
          const [],
          d(to),
        );
        final preview = DebtCalc.projectedInterest(
          principal: principal,
          terms: terms,
          date: date,
          dueDate: dueDate,
          to: to,
        );
        expect(preview.units, real.interest.units, reason: '$terms tới $to');
      }

      test('không kép, không quá hạn (đường lát 1)', () {
        expectSame(terms: base, date: '2026-01-01', to: '2027-01-01');
      });

      test('kép', () {
        expectSame(terms: compound, date: '2026-01-01', to: '2027-01-01');
        expectSame(terms: compound, date: '2026-01-31', to: '2026-08-14');
      });

      test('quá hạn suất riêng', () {
        final terms = base.copyWith(
          overdueRatePpm: 50000,
          overdueRateUnit: InterestRateUnit.month,
        );
        expectSame(
          terms: terms,
          date: '2026-01-01',
          dueDate: '2026-04-01',
          to: '2026-09-01',
        );
      });

      test('mốc từ hạn trả', () {
        expectSame(
          terms: base.copyWith(startsFrom: InterestStart.dueDate),
          date: '2026-01-01',
          dueDate: '2026-04-01',
          to: '2026-09-01',
        );
      });

      test('kép + quá hạn + hạn giữa tháng', () {
        final terms = compound.copyWith(
          overdueRatePpm: 50000,
          overdueRateUnit: InterestRateUnit.month,
        );
        expectSame(
          terms: terms,
          date: '2026-01-01',
          dueDate: '2026-01-16',
          to: '2026-12-01',
        );
      });

      test('số cụ thể: kép 3 tháng = 1.224.160đ', () {
        expect(
          DebtCalc.projectedInterest(
            principal: 20000000,
            terms: compound,
            date: '2026-01-01',
            to: '2026-04-01',
          ).units,
          van(1224160),
        );
      });

      test(
        'mốc từ hạn trả mà thiếu hạn trả thì báo lỗi to như interestBalance',
        () {
          expect(
            () => DebtCalc.projectedInterest(
              principal: 20000000,
              terms: base.copyWith(startsFrom: InterestStart.dueDate),
              date: '2026-01-01',
              to: '2026-04-01',
            ),
            throwsStateError,
          );
        },
      );
    },
  );
}
