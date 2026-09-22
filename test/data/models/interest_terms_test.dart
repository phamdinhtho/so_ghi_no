import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';

/// `InterestTerms` — the terms of one debt's interest (`BF-DEBT-04`).
///
/// The point of most of this file is the **invariants**: three combinations have
/// no meaning (compound + fixed, a half-set overdue rate, an overdue rate on a
/// from-due-date interest). They are refused where the value is *built*, because
/// the alternative is that they reach `DebtCalc` and get calculated anyway.
void main() {
  InterestTerms make({
    InterestMethod method = InterestMethod.declining,
    bool compound = false,
    InterestStart startsFrom = InterestStart.date,
    int? overdueRatePpm,
    InterestRateUnit? overdueRateUnit,
  }) => InterestTerms(
    ratePpm: 27800,
    rateUnit: InterestRateUnit.month,
    method: method,
    termMonths: 12,
    compound: compound,
    startsFrom: startsFrom,
    overdueRatePpm: overdueRatePpm,
    overdueRateUnit: overdueRateUnit,
  );

  group('mặc định = hành vi trước khi có tuỳ chọn nâng cao (BR-77 (a))', () {
    test('không kép, mốc từ ngày phát sinh, không lãi quá hạn riêng', () {
      const terms = InterestTerms(
        ratePpm: 27800,
        rateUnit: InterestRateUnit.month,
        method: InterestMethod.declining,
        termMonths: 12,
      );

      expect(terms.compound, isFalse);
      expect(terms.startsFrom, InterestStart.date);
      expect(terms.overdueRatePpm, isNull);
      expect(terms.overdueRateUnit, isNull);
    });
  });

  group('bất biến bị vi phạm thì KHÔNG dựng được giá trị', () {
    test('lãi kép + cách tính cố định (BR-65)', () {
      expect(
        () => make(method: InterestMethod.fixed, compound: true),
        throwsA(isA<AssertionError>()),
      );
    });

    test('lãi kép + giảm dần thì hợp lệ', () {
      expect(make(compound: true).compound, isTrue);
    });

    test(
      'lãi quá hạn thiếu đơn vị, hoặc đơn vị thiếu lãi (đi đôi với nhau)',
      () {
        expect(
          () => make(overdueRatePpm: 50000),
          throwsA(isA<AssertionError>()),
        );
        expect(
          () => make(overdueRateUnit: InterestRateUnit.month),
          throwsA(isA<AssertionError>()),
        );
      },
    );

    test(
      'lãi quá hạn phải dương: 0 và âm bị từ chối (để trống mới là "không có")',
      () {
        for (final bad in [0, -1]) {
          expect(
            () => make(
              overdueRatePpm: bad,
              overdueRateUnit: InterestRateUnit.month,
            ),
            throwsA(isA<AssertionError>()),
            reason: '$bad',
          );
        }
      },
    );

    test(
      'mốc từ hạn trả + lãi quá hạn riêng: lãi suất duy nhất đã là lãi quá hạn (BR-66)',
      () {
        expect(
          () => make(
            startsFrom: InterestStart.dueDate,
            overdueRatePpm: 50000,
            overdueRateUnit: InterestRateUnit.month,
          ),
          throwsA(isA<AssertionError>()),
        );
      },
    );

    test(
      'mốc từ hạn trả một mình, và lãi quá hạn với mốc từ ngày phát sinh, đều hợp lệ',
      () {
        expect(
          make(startsFrom: InterestStart.dueDate).startsFrom,
          InterestStart.dueDate,
        );
        expect(
          make(
            overdueRatePpm: 50000,
            overdueRateUnit: InterestRateUnit.year,
          ).overdueRatePpm,
          50000,
        );
      },
    );

    test('kép + từ hạn trả hợp lệ (kép đếm tháng từ ngày hạn trả)', () {
      final terms = make(compound: true, startsFrom: InterestStart.dueDate);
      expect(terms.compound, isTrue);
      expect(terms.startsFrom, InterestStart.dueDate);
    });
  });

  group('toMap / fromMap khứ hồi', () {
    test('mọi tổ hợp hợp lệ giữ nguyên qua bảng', () {
      final all = <InterestTerms>[
        make(),
        make(method: InterestMethod.fixed),
        make(compound: true),
        make(startsFrom: InterestStart.dueDate),
        make(compound: true, startsFrom: InterestStart.dueDate),
        make(overdueRatePpm: 50000, overdueRateUnit: InterestRateUnit.month),
        make(
          compound: true,
          overdueRatePpm: 333600,
          overdueRateUnit: InterestRateUnit.year,
        ),
      ];

      for (final terms in all) {
        expect(InterestTerms.fromMap(terms.toMap()), terms);
      }
    });

    test(
      'toMap dùng đúng cách viết của cột: 0/1, "date"/"due_date", null khi không có',
      () {
        final map = make(
          compound: true,
          startsFrom: InterestStart.dueDate,
        ).toMap();

        expect(map['compound'], 1);
        expect(map['starts_from'], 'due_date');
        expect(map['overdue_rate_ppm'], isNull);
        expect(map['overdue_rate_unit'], isNull);
        expect(make().toMap()['compound'], 0);
        expect(make().toMap()['starts_from'], 'date');
      },
    );

    test('một dòng từ v2 (KHÔNG có bốn cột mới) đọc ra mặc định', () {
      final terms = InterestTerms.fromMap({
        'rate_ppm': 27800,
        'rate_unit': 'month',
        'method': 'fixed',
        'term_months': 6,
      });

      expect(terms.compound, isFalse);
      expect(terms.startsFrom, InterestStart.date);
      expect(terms.overdueRatePpm, isNull);
      expect(terms.method, InterestMethod.fixed);
    });

    test('giá trị lạ trong cột bị từ chối, không đoán', () {
      expect(
        () => InterestTerms.fromMap({
          'rate_ppm': 1,
          'rate_unit': 'month',
          'method': 'declining',
          'term_months': 1,
          'starts_from': 'someday',
        }),
        throwsArgumentError,
      );
    });
  });

  group('InterestStart', () {
    test('storageValue là cách viết của cột, và đọc ngược đúng', () {
      expect(InterestStart.date.storageValue, 'date');
      expect(InterestStart.dueDate.storageValue, 'due_date');
      for (final value in InterestStart.values) {
        expect(InterestStart.fromStorage(value.storageValue), value);
      }
    });
  });
}
