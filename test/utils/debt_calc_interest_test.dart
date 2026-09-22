import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/debt.dart';
import 'package:so_ghi_no/data/models/debt_direction.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/data/models/payment.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// `BF-DEBT-04` — lãi suất. Toàn bộ phép tính tiền của lãi nằm trong
/// `DebtCalc` (rule 2), nên đây là chỗ duy nhất phải đúng.
///
/// Số kỳ vọng được tính **tay** từ công thức nghiệp vụ, không copy từ output của
/// chính hàm đang test: `20.000.000 × 2% = 400.000` là phép nhân người dùng tự
/// bấm được bằng máy tính bỏ túi — đó là điểm của `BR-53`/`BR-54`.
///
/// Đơn vị `Van` = 0,0001 đồng, nên 400.000đ = `4_000_000_000` vạn.
void main() {
  // 2%/tháng, và 33,36%/năm là CÙNG một lãi (BR-64).
  const declining = InterestTerms(
    ratePpm: 20000,
    rateUnit: InterestRateUnit.month,
    method: InterestMethod.declining,
    termMonths: 12,
  );
  final fixed = declining.copyWith(method: InterestMethod.fixed);

  Debt debt({
    int id = 1,
    int principal = 20000000,
    String date = '2026-01-01',
    InterestTerms? interest = declining,
    DebtDirection direction = DebtDirection.lend,
    String? dueDate,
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
  int dong(Van v) => v.units ~/ Van.perDong;

  group('Van — làm tròn gần nhất, 0,5 lên (BR-62)', () {
    test('lẻ dưới 0,5 xuống, từ 0,5 lên', () {
      expect(const Van(12345678).roundedDong, 1235); // 1.234,5678
      expect(const Van(12344999).roundedDong, 1234); // 1.234,4999
      expect(const Van(12345000).roundedDong, 1235, reason: '0,5 đúng thì lên');
      expect(const Van(10000).roundedDong, 1);
      expect(const Van(0).roundedDong, 0);
      expect(const Van(4999).roundedDong, 0);
      expect(const Van(5000).roundedDong, 1);
    });

    test('số âm: lên nghĩa là về phía +∞, nên −0,5 là 0 chứ không phải −1', () {
      expect(const Van(-4999).roundedDong, 0);
      expect(
        const Van(-5000).roundedDong,
        0,
        reason: 'hoà giữa còn nợ và dư = tất toán',
      );
      expect(const Van(-5001).roundedDong, -1);
      expect(const Van(-14334).roundedDong, -1); // −1,4334
      expect(const Van(-15000).roundedDong, -1);
      expect(const Van(-15001).roundedDong, -2);
    });

    test(
      'fromDong nhân đúng và từ chối số quá giới hạn thay vì tràn im lặng',
      () {
        expect(Van.fromDong(1).units, 10000);
        expect(Van.fromDong(-3).units, -30000);
        expect(Van.fromDong(Van.maxDong).units, Van.maxDong * 10000);
        expect(() => Van.fromDong(Van.maxDong + 1), throwsStateError);
      },
    );
  });

  group('đếm thời gian 30/360 — BR-54', () {
    /// Lãi của 1 đồng giả định qua khoảng [from]→[to], quy về số "ngày360" bằng
    /// cách lấy gốc đủ lớn để phép chia nguyên không làm mất chữ số nào.
    int days360(String from, String to) {
      // 3_000_000_000 đồng × ratePpm 10_000 (1%/tháng) × days / 3000 vạn:
      // mỗi ngày360 cho đúng 10_000_000_000 vạn (1.000.000đ) — chia hết, nên đếm ngược
      // được số ngày mà không sai số.
      final v = DebtCalc.interestBetween(
        principal: 3000000000,
        terms: const InterestTerms(
          ratePpm: 10000,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 1,
        ),
        from: from,
        to: to,
      );
      return v.units ~/ 10000000000;
    }

    test('mỗi tháng tròn = đúng 30 ngày, dù tháng 28, 30 hay 31 ngày', () {
      expect(days360('2026-01-15', '2026-02-15'), 30);
      expect(days360('2026-02-15', '2026-03-15'), 30);
      expect(days360('2026-04-15', '2026-05-15'), 30);
      expect(days360('2026-01-01', '2027-01-01'), 360);
    });

    test('ngày cuối tháng tính là 30: 31/01 → 28/02 là ĐÚNG MỘT tháng', () {
      expect(days360('2026-01-31', '2026-02-28'), 30);
      expect(days360('2026-01-30', '2026-02-28'), 30);
      expect(days360('2028-01-31', '2028-02-29'), 30, reason: 'năm nhuận');
      expect(days360('2026-04-30', '2026-05-31'), 30);
    });

    test('ngày lẻ đếm từng ngày trong tháng', () {
      expect(days360('2026-09-21', '2026-09-22'), 1);
      expect(days360('2026-09-21', '2026-10-01'), 10);
      expect(days360('2026-09-21', '2027-01-01'), 100);
    });

    test(
      'hệ quả đã chấp nhận: năm nhuận 28/02 → 29/02 đếm 2 ngày, 29/02 → 01/03 là 1',
      () {
        expect(days360('2028-02-28', '2028-02-29'), 2);
        expect(days360('2028-02-29', '2028-03-01'), 1);
      },
    );

    test('CỘNG ĐƯỢC tuyệt đối: a→b + b→c == a→c, cho mọi bộ ba ngày', () {
      // Tính chất khiến khoản đổi gốc giữa chừng cộng lại khớp đoạn gộp.
      final dates = <String>[
        '2026-01-01',
        '2026-01-15',
        '2026-01-30',
        '2026-01-31',
        '2026-02-01',
        '2026-02-27',
        '2026-02-28',
        '2026-03-01',
        '2026-03-31',
        '2026-04-30',
        '2026-12-31',
        '2027-01-01',
        '2028-02-28',
        '2028-02-29',
        '2028-03-01',
        '2029-02-28',
      ]..sort();
      for (var i = 0; i < dates.length; i++) {
        for (var j = i; j < dates.length; j++) {
          for (var k = j; k < dates.length; k++) {
            expect(
              days360(dates[i], dates[j]) + days360(dates[j], dates[k]),
              days360(dates[i], dates[k]),
              reason: '${dates[i]} → ${dates[j]} → ${dates[k]}',
            );
          }
        }
      }
    });

    test('ngày sau sớm hơn ngày trước: 0, không âm (BR-54)', () {
      expect(days360('2026-09-21', '2026-09-01'), 0);
    });
  });

  group('lãi một đoạn, không có lần trả — AC-DEBT-04-02', () {
    const oneP = InterestTerms(
      ratePpm: 10000, // 1%/tháng
      rateUnit: InterestRateUnit.month,
      method: InterestMethod.declining,
      termMonths: 12,
    );

    Van between(
      String from,
      String to, {
      int principal = 100000,
      InterestTerms t = oneP,
    }) => DebtCalc.interestBetween(
      principal: principal,
      terms: t,
      from: from,
      to: to,
    );

    test('3 tháng tròn = 3.000,0000đ đúng, không làm tròn từng ngày', () {
      expect(between('2026-09-21', '2026-12-21').units, 30000000);
    });

    test('3 tháng + 10 ngày lẻ = 3.333,3333đ (ngày lẻ = lãi tháng ÷ 30)', () {
      // 3.000 + 10 × 1.000/30 = 3.333,3333… — cắt phần dưới 0,0001.
      expect(between('2026-09-21', '2027-01-01').units, 33333333);
    });

    test(
      '20.000.000đ × 2% = 400.000đ MỘT tháng, dù tháng có 28 hay 31 ngày',
      () {
        for (final range in [
          ['2026-02-01', '2026-03-01'], // tháng 28 ngày
          ['2026-03-01', '2026-04-01'], // tháng 31 ngày
          ['2026-04-01', '2026-05-01'], // tháng 30 ngày
        ]) {
          expect(
            dong(
              between(range[0], range[1], principal: 20000000, t: declining),
            ),
            400000,
            reason: '${range[0]} → ${range[1]}',
          );
        }
      },
    );

    test('lãi nhỏ dưới 1 đồng/ngày vẫn tích luỹ đúng từng phần (EC-09)', () {
      // 100.000đ × 1%/tháng ÷ 30 = 33,3333đ/ngày — không làm tròn về 33.
      expect(between('2026-09-21', '2026-09-22').units, 333333);
      expect(
        between('2026-09-21', '2026-09-24').units,
        1000000,
        reason:
            '3 ngày cắt MỘT lần trên cả đoạn = đúng 100đ, không phải 3 × 33,3333',
      );
    });

    test(
      'tháng và năm cho CÙNG kết quả: 2,78%/tháng == 33,36%/năm (BR-64)',
      () {
        const month = InterestTerms(
          ratePpm: 27800,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 12,
        );
        final year = month.copyWith(
          ratePpm: 333600,
          rateUnit: InterestRateUnit.year,
        );

        for (final to in [
          '2026-10-21',
          '2026-12-05',
          '2027-09-21',
          '2029-03-31',
        ]) {
          expect(
            between('2026-09-21', to, principal: 12345678, t: year),
            between('2026-09-21', to, principal: 12345678, t: month),
            reason: to,
          );
        }
      },
    );

    test(
      'gốc lớn không tràn 64 bit; quá giới hạn thì ném lỗi, KHÔNG quấn vòng',
      () {
        // 9e14 đồng × 100%/tháng × 1 tháng = 9e14 đồng lãi → 9e18 vạn: vừa int64.
        const wild = InterestTerms(
          ratePpm: 1000000,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 1,
        );
        expect(
          between(
            '2026-01-01',
            '2026-02-01',
            principal: Van.maxDong,
            t: wild,
          ).units,
          Van.maxDong * 10000,
        );
        // Hai tháng nữa thì kết quả vượt int64 — phải ném, không trả số âm.
        expect(
          () => between(
            '2026-01-01',
            '2027-01-01',
            principal: Van.maxDong,
            t: wild,
          ),
          throwsStateError,
        );
      },
    );
  });

  group('interestBalance — lần trả áp LÃI TRƯỚC, GỐC SAU (BR-56)', () {
    test('chưa trả gì: lãi = số tháng × lãi tháng, gốc nguyên', () {
      final b = DebtCalc.interestBalance(debt(), const [], d('2026-02-01'));

      expect(dong(b.interest), 400000);
      expect(dong(b.principal), 20000000);
      expect(b.dueRounded, 20400000);
    });

    test(
      'KHÔNG có lãi trên lãi: 3 tháng chưa trả = đúng 3 × 400.000 (BR-53)',
      () {
        final b = DebtCalc.interestBalance(debt(), const [], d('2026-04-01'));

        // Lãi kép sẽ ra 20.000.000 × (1,02³ − 1) = 1.224.160.
        expect(dong(b.interest), 1200000);
      },
    );

    test(
      'TRẢ MỘT PHẦN chỉ đủ lãi: gốc KHÔNG đổi, lãi còn lại giảm (EC-02, BR-14)',
      () {
        // 400.000 lãi đã tích luỹ; trả 100.000.
        final b = DebtCalc.interestBalance(debt(), [
          pay(100000, '2026-02-01'),
        ], d('2026-02-01'));

        expect(dong(b.principal), 20000000, reason: 'gốc không được động vào');
        expect(dong(b.interest), 300000);
      },
    );

    test('trả vượt lãi thì phần vượt vào gốc (AC-05)', () {
      final b = DebtCalc.interestBalance(
        debt(),
        [pay(5400000, '2026-02-01')], // 400.000 lãi + 5.000.000 gốc
        d('2026-02-01'),
      );

      expect(b.interest, Van.zero);
      expect(dong(b.principal), 15000000);
      expect(b.dueRounded, 15000000);
    });

    test('TRẢ ĐÚNG BẰNG gốc + lãi → tất toán, lãi dừng (AC-08)', () {
      final b = DebtCalc.interestBalance(
        debt(),
        [pay(20400000, '2026-02-01')],
        d('2026-09-01'), // 7 tháng sau — không được tích thêm gì
      );

      expect(b.dueRounded, 0);
      expect(b.interest, Van.zero);
      expect(b.principal, Van.zero);
    });

    test(
      'TRẢ DƯ: gốc ÂM (không kẹp về 0), lãi dừng từ ngày đó (BR-15, AC-06)',
      () {
        final b = DebtCalc.interestBalance(
          debt(),
          [pay(25000000, '2026-02-01')],
          d('2027-02-01'), // một năm sau
        );

        // 25.000.000 − 400.000 lãi = 24.600.000 vào gốc 20.000.000.
        expect(dong(b.principal), -4600000);
        expect(b.interest, Van.zero, reason: 'lãi không chạy trên số âm');
        expect(b.dueRounded, -4600000);
      },
    );

    test('trả còn thiếu gốc thì lãi VẪN chạy tiếp trên phần gốc còn lại', () {
      final b = DebtCalc.interestBalance(
        debt(),
        [pay(400000 + 15000000, '2026-02-01')], // còn 5.000.000 gốc
        d('2026-03-01'),
      );

      expect(dong(b.principal), 5000000);
      expect(dong(b.interest), 100000, reason: '5.000.000 × 2%');
    });

    test('hôm nay TRƯỚC ngày phát sinh: lãi 0, không âm (AC-13)', () {
      final b = DebtCalc.interestBalance(
        debt(date: '2026-09-21'),
        const [],
        d('2026-09-01'),
      );

      expect(b.interest, Van.zero);
      expect(b.dueRounded, 20000000);
    });

    test('hôm nay ĐÚNG ngày phát sinh: lãi 0', () {
      final b = DebtCalc.interestBalance(debt(), const [], d('2026-01-01'));
      expect(b.interest, Van.zero);
    });

    test('giờ trong ngày không ảnh hưởng: so theo NGÀY', () {
      final b = DebtCalc.interestBalance(
        debt(),
        const [],
        DateTime(2026, 2, 1, 23, 59, 59),
      );
      expect(dong(b.interest), 400000);
    });

    test('lần trả TRƯỚC ngày phát sinh coi như trả cùng ngày phát sinh', () {
      final b = DebtCalc.interestBalance(debt(date: '2026-02-01'), [
        pay(5000000, '2026-01-01'),
      ], d('2026-03-01'));

      // Trả 5.000.000 ngay từ đầu → gốc 15.000.000, một tháng lãi 300.000.
      expect(dong(b.principal), 15000000);
      expect(dong(b.interest), 300000);
    });

    test('lần trả của khoản KHÁC bị bỏ qua', () {
      final b = DebtCalc.interestBalance(debt(), [
        pay(20000000, '2026-02-01', debtId: 99),
      ], d('2026-02-01'));
      expect(b.dueRounded, 20400000);
    });

    test(
      'hai lần trả cùng ngày phát lại theo thứ tự nhập, kết quả không đổi theo thứ tự đưa vào',
      () {
        final first = pay(100000, '2026-02-01');
        final second = pay(5000000, '2026-02-01');
        final a = DebtCalc.interestBalance(debt(), [
          first,
          second,
        ], d('2026-03-01'));
        final b = DebtCalc.interestBalance(debt(), [
          second,
          first,
        ], d('2026-03-01'));

        expect(a, b);
      },
    );

    test('nhiều đoạn gốc đổi giữa chừng cộng lại khớp tính tay', () {
      // 01/01 → 01/02: 20.000.000 × 2% = 400.000. Trả 5.400.000 (400.000 lãi + 5.000.000 gốc).
      // 01/02 → 16/02: 15.000.000 × 2% ÷ 2 = 150.000. Trả 150.000 + 3.000.000.
      // 16/02 → 01/03: 12.000.000 × 2% ÷ 2 = 120.000.
      final b = DebtCalc.interestBalance(debt(), [
        pay(5400000, '2026-02-01'),
        pay(3150000, '2026-02-16'),
      ], d('2026-03-01'));

      expect(dong(b.principal), 12000000);
      expect(dong(b.interest), 120000);
    });
  });

  group('cách tính — AC-DEBT-04-19/20/21/23', () {
    final paidInFull = [pay(5400000, '2026-02-01')]; // gốc còn 15.000.000

    test(
      'GIẢM DẦN: trả bớt gốc thì lãi các tháng sau giảm (20tr·2%: 400.000 → 300.000)',
      () {
        final b = DebtCalc.interestBalance(debt(), paidInFull, d('2026-03-01'));

        expect(dong(b.interest), 300000);
      },
    );

    test('CỐ ĐỊNH: trả bớt gốc mà lãi VẪN 400.000 trên gốc ban đầu', () {
      final b = DebtCalc.interestBalance(
        debt(interest: fixed),
        paidInFull,
        d('2026-03-01'),
      );

      expect(dong(b.interest), 400000);
      expect(dong(b.principal), 15000000);
    });

    test('cố định LỚN HƠN giảm dần sau khi trả bớt gốc', () {
      final fixedI = DebtCalc.interestBalance(
        debt(interest: fixed),
        paidInFull,
        d('2026-04-01'),
      ).interest;
      final decliningI = DebtCalc.interestBalance(
        debt(),
        paidInFull,
        d('2026-04-01'),
      ).interest;

      expect(fixedI.units, greaterThan(decliningI.units));
    });

    test('CHƯA trả gì: hai cách cho CÙNG một số (AC-21)', () {
      for (final today in ['2026-02-01', '2026-06-17', '2027-01-01']) {
        expect(
          DebtCalc.interestBalance(debt(interest: fixed), const [], d(today)),
          DebtCalc.interestBalance(debt(), const [], d(today)),
          reason: today,
        );
      }
    });

    test('cố định cũng DỪNG khi tất toán hoặc trả dư', () {
      for (final amount in [20400000, 25000000]) {
        final b = DebtCalc.interestBalance(debt(interest: fixed), [
          pay(amount, '2026-02-01'),
        ], d('2027-02-01'));
        expect(b.interest, Van.zero, reason: '$amount');
      }
    });

    test('cố định + trả chỉ đủ lãi: gốc ban đầu vẫn là gốc tính lãi', () {
      final b = DebtCalc.interestBalance(debt(interest: fixed), [
        pay(400000, '2026-02-01'),
      ], d('2026-03-01'));
      expect(dong(b.interest), 400000);
      expect(dong(b.principal), 20000000);
    });
  });

  group(
    'sau kỳ hạn lãi chạy tiếp; trả sớm thì dừng — AC-DEBT-04-50 (BR-63)',
    () {
      test(
        'kỳ hạn 6 tháng, 12 tháng sau vẫn chưa trả: lãi chạy đủ 12 tháng',
        () {
          final b = DebtCalc.interestBalance(
            debt(interest: declining.copyWith(termMonths: 6)),
            const [],
            d('2027-01-01'),
          );

          expect(
            dong(b.interest),
            4800000,
            reason: '12 × 400.000, không dừng ở tháng 6',
          );
        },
      );

      test('trả hết TRƯỚC kỳ hạn: lãi dừng ở ngày trả hết', () {
        final b = DebtCalc.interestBalance(
          debt(interest: declining.copyWith(termMonths: 6)),
          [pay(20800000, '2026-03-01')], // 2 tháng lãi + gốc
          d('2027-01-01'),
        );

        expect(b.dueRounded, 0);
        expect(b.interest, Van.zero);
      });
    },
  );

  group('AC-DEBT-04-44 — tất toán xét trên số ĐÃ LÀM TRÒN (BR-62)', () {
    // 1.000.000đ, 3,7037%/tháng, đúng 1 ngày360 → lãi 1.234,5666đ.
    // Số tất toán chính xác: 1.001.234,5666đ.
    final odd = debt(
      principal: 1000000,
      interest: declining.copyWith(ratePpm: 37037),
    );
    final today = d('2026-01-02');

    test('số tiền tất toán chính xác đúng như tính tay', () {
      final b = DebtCalc.interestBalance(odd, const [], today);

      expect(b.interest.units, 12345666);
      expect((b.principal + b.interest).units, 10012345666);
      expect(b.dueRounded, 1001235);
    });

    test('trả 1.001.235 (dư 0,4334) → TẤT TOÁN, không phải trả dư', () {
      final p = [pay(1001235, '2026-01-02')];

      expect(DebtCalc.remaining(odd, p, today: today), 0);
      expect(DebtCalc.status(odd, p, today: today), DebtStatus.settled);
      expect(DebtCalc.isDone(odd, p, today: today), isTrue);
      expect(DebtCalc.overpayBy(odd, const [], 1001235, today: today), 0);
    });

    test('trả 1.001.234 (thiếu 0,5666) → còn 1đ, CHƯA tất toán', () {
      final p = [pay(1001234, '2026-01-02')];

      expect(DebtCalc.remaining(odd, p, today: today), 1);
      expect(DebtCalc.status(odd, p, today: today), DebtStatus.partial);
      expect(DebtCalc.isDone(odd, p, today: today), isFalse);
    });

    test('trả 1.001.236 (dư 1,4334) → TRẢ DƯ 1đ, remaining ÂM, không kẹp', () {
      final p = [pay(1001236, '2026-01-02')];

      expect(DebtCalc.remaining(odd, p, today: today), -1);
      expect(DebtCalc.status(odd, p, today: today), DebtStatus.settled);
      expect(
        DebtCalc.isDone(odd, p, today: today),
        isFalse,
        reason: 'trả dư không phải "đã xong" (BR-48)',
      );
      expect(DebtCalc.overpayBy(odd, const [], 1001236, today: today), 1);
    });

    test('remainingAfter và settleAmount dùng cùng số đã làm tròn', () {
      expect(DebtCalc.settleAmount(odd, const [], today: today), 1001235);
      expect(DebtCalc.remainingAfter(odd, const [], 1001235, today: today), 0);
      expect(DebtCalc.remainingAfter(odd, const [], 1001234, today: today), 1);
    });
  });

  group('BR-58 — trần 20%/năm chỉ để CẢNH BÁO', () {
    test('2,78%/tháng = 33,36%/năm vượt', () {
      expect(
        DebtCalc.exceedsCivilRateCap(27800, InterestRateUnit.month),
        isTrue,
      );
    });

    test('đúng 20%/năm KHÔNG vượt; nhích lên 1 đơn vị thì vượt', () {
      expect(
        DebtCalc.exceedsCivilRateCap(200000, InterestRateUnit.year),
        isFalse,
      );
      expect(
        DebtCalc.exceedsCivilRateCap(200001, InterestRateUnit.year),
        isTrue,
      );
    });

    test(
      'biên theo tháng: 1,6666%/tháng = 19,9992%/năm không vượt, 1,6667% vượt',
      () {
        expect(
          DebtCalc.exceedsCivilRateCap(16666, InterestRateUnit.month),
          isFalse,
        );
        expect(
          DebtCalc.exceedsCivilRateCap(16667, InterestRateUnit.month),
          isTrue,
        );
      },
    );

    test('lãi thấp không cảnh báo', () {
      expect(
        DebtCalc.exceedsCivilRateCap(10000, InterestRateUnit.month),
        isFalse,
      );
      expect(
        DebtCalc.exceedsCivilRateCap(100000, InterestRateUnit.year),
        isFalse,
      );
    });
  });

  group('termEnd — hạn trả từ kỳ hạn (BR-63, REQ-2.3)', () {
    test('cộng đúng số tháng', () {
      expect(DebtCalc.termEnd('2026-09-21', 12), '2027-09-21');
      expect(DebtCalc.termEnd('2026-09-21', 6), '2027-03-21');
      expect(DebtCalc.termEnd('2026-01-15', 1), '2026-02-15');
      expect(
        DebtCalc.termEnd('2026-11-05', 3),
        '2027-02-05',
        reason: 'qua năm',
      );
    });

    test(
      'tháng đích ngắn hơn thì lấy NGÀY CUỐI THÁNG, không tràn sang tháng sau',
      () {
        expect(DebtCalc.termEnd('2026-01-31', 1), '2026-02-28');
        expect(
          DebtCalc.termEnd('2028-01-31', 1),
          '2028-02-29',
          reason: 'năm nhuận',
        );
        expect(DebtCalc.termEnd('2026-08-31', 1), '2026-09-30');
        expect(DebtCalc.termEnd('2026-01-30', 1), '2026-02-28');
      },
    );

    test('kỳ hạn dài và ngày 29–31 giữ đúng ngày khi tháng đích đủ dài', () {
      expect(DebtCalc.termEnd('2026-01-31', 2), '2026-03-31');
      expect(DebtCalc.termEnd('2026-01-31', 12), '2027-01-31');
      expect(DebtCalc.termEnd('2026-01-31', 60), '2031-01-31');
    });
  });

  group('interestPaid — lãi ĐÃ TRẢ, cho hộp xác nhận xoá (REQ-11.3, BR-21)', () {
    test(
      'trả 5.400.000 vào 400.000 lãi + 5.000.000 gốc → lãi đã trả 400.000',
      () {
        final b = DebtCalc.interestBalance(debt(), [
          pay(5400000, '2026-02-01'),
        ], d('2026-02-01'));

        expect(dong(b.interestPaid), 400000);
      },
    );

    test('nhiều lần trả: cộng dồn phần vào lãi, không tính phần vào gốc', () {
      final b = DebtCalc.interestBalance(debt(), [
        pay(400000, '2026-02-01'),
        pay(5000000, '2026-02-01'),
        pay(300000 + 100000, '2026-03-01'),
      ], d('2026-03-01'));

      // 400.000 (lãi T1) + 5.000.000 vào gốc; T2 lãi trên 15tr = 300.000, trả 400.000
      // → 300.000 vào lãi, 100.000 vào gốc.
      expect(dong(b.interestPaid), 700000);
    });

    test('chưa trả gì: 0', () {
      expect(
        DebtCalc.interestBalance(
          debt(),
          const [],
          d('2026-06-01'),
        ).interestPaid,
        Van.zero,
      );
    });

    test(
      'theo chiều: TÁCH riêng lend và borrow, khoản không lãi không đóng góp',
      () {
        final lend = debt(id: 1);
        final borrow = debt(id: 2, direction: DebtDirection.borrow);
        final plain = debt(id: 3, interest: null);
        final payments = [
          pay(5400000, '2026-02-01', debtId: 1),
          pay(20400000, '2026-02-01', debtId: 2),
          pay(20000000, '2026-02-01', debtId: 3),
        ];

        final paid = DebtCalc.interestPaidByDirection(
          [lend, borrow, plain],
          payments,
          d('2026-02-01'),
        );

        expect(dong(paid.lend), 400000);
        expect(dong(paid.borrow), 400000);
        expect(
          paid.lend,
          isNot(Van.fromDong(800000)),
          reason: 'không cộng hai chiều',
        );
      },
    );

    test('không khoản nào có lãi: cả hai chiều bằng 0', () {
      final paid = DebtCalc.interestPaidByDirection(
        [debt(interest: null)],
        const [],
        d('2026-02-01'),
      );
      expect(paid, (lend: Van.zero, borrow: Van.zero));
    });
  });
}
