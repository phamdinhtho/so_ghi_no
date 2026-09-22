import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/interest_terms.dart';
import 'package:so_ghi_no/features/interest_core/interest_draft.dart';
import 'package:so_ghi_no/utils/debt_calc.dart';

/// `InterestDraft` — what may be typed and what may be saved (`BF-DEBT-04`
/// `AC-16`, `AC-22`, `AC-52`).
///
/// Pure Dart, so no widget is needed: the form is a thin shell over these rules.
void main() {
  group('ratePpm — đọc số bằng số nguyên, không qua double', () {
    test('2,78% → 27.800 ppm; dấu chấm và dấu phẩy đều được', () {
      expect(const InterestDraft(rateText: '2,78').ratePpm, 27800);
      expect(const InterestDraft(rateText: '2.78').ratePpm, 27800);
    });

    test('đủ 4 số thập phân của % = 1 ppm mỗi đơn vị', () {
      expect(const InterestDraft(rateText: '0,0001').ratePpm, 1);
      expect(const InterestDraft(rateText: '1,2345').ratePpm, 12345);
      expect(const InterestDraft(rateText: '999,9999').ratePpm, 9999999);
    });

    test('số nguyên và số có ít thập phân được đệm đúng', () {
      expect(const InterestDraft(rateText: '2').ratePpm, 20000);
      expect(const InterestDraft(rateText: '1,5').ratePpm, 15000);
      expect(const InterestDraft(rateText: '0,05').ratePpm, 500);
      expect(const InterestDraft(rateText: ',5').ratePpm, 5000);
      expect(
        const InterestDraft(rateText: '3,').ratePpm,
        30000,
        reason: 'đang gõ dở dấu phẩy',
      );
    });

    test(
      'không có phép làm tròn ngầm: 2,7 khác 2,70 khác 2,7000 chỉ ở cách viết',
      () {
        expect(const InterestDraft(rateText: '2,7').ratePpm, 27000);
        expect(const InterestDraft(rateText: '2,70').ratePpm, 27000);
        expect(const InterestDraft(rateText: '2,7000').ratePpm, 27000);
      },
    );
  });

  group('rỗng và 0 nghĩa là KHÔNG lãi (BR-52, AC-DEBT-04-52)', () {
    test('rỗng: isOn == false, toTerms == null, không lỗi', () {
      const d = InterestDraft();

      expect(d.ratePpm, 0);
      expect(d.isOn, isFalse);
      expect(d.rateInvalid, isFalse);
      expect(d.termMissing, isFalse, reason: 'không lãi thì không hỏi kỳ hạn');
      expect(d.toTerms(), isNull);
    });

    test('0, 0,0 và 0,0000 cũng là không lãi', () {
      for (final text in ['0', '0,0', '0,0000', '00']) {
        final d = InterestDraft(rateText: text);
        expect(d.isOn, isFalse, reason: text);
        expect(d.toTerms(), isNull, reason: text);
      }
    });

    test(
      'không lãi thì kỳ hạn và cách tính KHÔNG được ghi nhận dù đã chọn',
      () {
        const d = InterestDraft(termMonths: 12, method: InterestMethod.fixed);
        expect(d.toTerms(), isNull);
      },
    );
  });

  group(
    'nhập không hợp lệ bị từ chối, KHÔNG làm tròn thầm (AC-DEBT-04-52)',
    () {
      test('quá 4 số thập phân', () {
        const d = InterestDraft(rateText: '2,78912');

        expect(d.ratePpm, isNull);
        expect(d.rateInvalid, isTrue);
        expect(d.toTerms(), isNull);
        expect(InterestDraft.isTypable('2,78912'), isFalse);
      });

      test('số âm, chữ, hai dấu phân cách, quá 3 chữ số nguyên', () {
        for (final text in ['-1', '2,,7', '2,7,8', 'abc', '1000', '2 %']) {
          expect(
            const InterestDraft().copyWith(rateText: text).rateInvalid,
            isTrue,
            reason: text,
          );
          expect(InterestDraft.isTypable(text), isFalse, reason: text);
        }
      });

      test('isTypable khớp đúng với ratePpm hiểu được: không lệch nhau', () {
        for (final text in [
          '',
          '0',
          '2',
          '2,',
          ',5',
          '2,78',
          '2.7800',
          '999,9999',
        ]) {
          expect(InterestDraft.isTypable(text), isTrue, reason: text);
          expect(
            InterestDraft(rateText: text).ratePpm,
            isNotNull,
            reason: text,
          );
        }
      });
    },
  );

  group('kỳ hạn bắt buộc khi có lãi (AC-DEBT-04-16, REQ-2.1)', () {
    const on = InterestDraft(rateText: '2,78');

    test('có lãi mà chưa chọn kỳ hạn → lỗi, không lưu được', () {
      expect(on.isOn, isTrue);
      expect(on.termMissing, isTrue);
      expect(on.termError, isNotNull);
      expect(on.toTerms(), isNull);
    });

    test('0, âm hoặc quá 600 tháng cũng là thiếu kỳ hạn', () {
      for (final months in [0, -3, 601, 120000]) {
        final d = on.copyWith(termMonths: months);
        expect(d.termMissing, isTrue, reason: '$months');
        expect(d.toTerms(), isNull, reason: '$months');
      }
    });

    test('1 đến 600 tháng hợp lệ, gồm cả các mốc gợi ý', () {
      for (final months in [1, 6, 12, 24, 36, 60, 600]) {
        final d = on.copyWith(termMonths: months);
        expect(d.termMissing, isFalse, reason: '$months');
        expect(d.termError, isNull);
        expect(d.toTerms()!.termMonths, months);
      }
    });
  });

  group('toTerms — đúng đơn vị và cách tính đã chọn', () {
    test('2,78%/tháng giảm dần 12 tháng', () {
      final terms = const InterestDraft(
        rateText: '2,78',
        termMonths: 12,
      ).toTerms()!;

      expect(terms.ratePpm, 27800);
      expect(terms.rateUnit, InterestRateUnit.month);
      expect(terms.method, InterestMethod.declining);
      expect(terms.termMonths, 12);
    });

    test(
      '33,36%/năm cố định giữ đúng đơn vị NĂM (BR-64: nhớ đơn vị đã nhập)',
      () {
        final terms = const InterestDraft(
          rateText: '33,36',
          unit: InterestRateUnit.year,
          termMonths: 6,
          method: InterestMethod.fixed,
        ).toTerms()!;

        expect(terms.ratePpm, 333600);
        expect(terms.rateUnit, InterestRateUnit.year);
        expect(terms.method, InterestMethod.fixed);
      },
    );
  });

  group('fromTerms — mở lại đúng như người dùng đã nhập (BR-64)', () {
    test('khứ hồi terms → draft → terms giữ nguyên, cả hai đơn vị', () {
      for (final terms in const [
        InterestTerms(
          ratePpm: 27800,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 12,
        ),
        InterestTerms(
          ratePpm: 333600,
          rateUnit: InterestRateUnit.year,
          method: InterestMethod.fixed,
          termMonths: 6,
        ),
        InterestTerms(
          ratePpm: 1,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 1,
        ),
        InterestTerms(
          ratePpm: 9999999,
          rateUnit: InterestRateUnit.year,
          method: InterestMethod.fixed,
          termMonths: 600,
        ),
      ]) {
        expect(InterestDraft.fromTerms(terms).toTerms(), terms);
      }
    });

    test('null → draft trống (không lãi)', () {
      expect(InterestDraft.fromTerms(null), const InterestDraft());
      expect(InterestDraft.fromTerms(null).isOn, isFalse);
    });

    test(
      '2,78%/tháng hiện lại là "2,78" và đơn vị tháng, KHÔNG đổi thành 33,36 năm',
      () {
        final draft = InterestDraft.fromTerms(
          const InterestTerms(
            ratePpm: 27800,
            rateUnit: InterestRateUnit.month,
            method: InterestMethod.declining,
            termMonths: 12,
          ),
        );

        expect(draft.rateText, '2,78');
        expect(draft.unit, InterestRateUnit.month);
      },
    );
  });

  group('formatRatePpm', () {
    test('bỏ số 0 thừa ở cuối, giữ dấu phẩy', () {
      expect(formatRatePpm(27800), '2,78');
      expect(formatRatePpm(20000), '2');
      expect(formatRatePpm(12345), '1,2345');
      expect(formatRatePpm(1), '0,0001');
      expect(formatRatePpm(500), '0,05');
      expect(formatRatePpm(333600), '33,36');
      expect(formatRatePpm(0), '0');
    });
  });

  group('mặc định của mọi mục nâng cao = hành vi lát 1 (BR-77 (a))', () {
    test('không đụng vào mục nào thì toTerms cho đúng điều khoản lát 1', () {
      const d = InterestDraft(rateText: '2,78', termMonths: 12);

      final terms = d.toTerms()!;
      expect(terms.compound, isFalse);
      expect(terms.startsFrom, InterestStart.date);
      expect(terms.overdueRatePpm, isNull);
      expect(terms.overdueRateUnit, isNull);
      expect(d.advancedCount, 0);
      expect(d.summaryChips(), isEmpty);
      expect(d.advancedError(null), isNull);
    });
  });

  group('lãi kép — cần xác nhận và chỉ đi với giảm dần (AC-54, REQ-5.1)', () {
    const on = InterestDraft(rateText: '2', termMonths: 12);

    test('bật kép mà chưa tick xác nhận: KHÔNG lưu được, và nói vì sao', () {
      final d = on.copyWith(compound: true);

      expect(d.toTerms(), isNull);
      expect(d.advancedError(null), contains('xác nhận'));
    });

    test('bật kép và đã tick xác nhận: lưu được, không còn lỗi', () {
      final d = on.copyWith(compound: true, compoundAgreed: true);

      expect(d.toTerms()!.compound, isTrue);
      expect(d.advancedError(null), isNull);
    });

    test('kép + cố định: không lưu, lời nói rõ là do cách tính', () {
      final d = on.copyWith(
        compound: true,
        compoundAgreed: true,
        method: InterestMethod.fixed,
      );

      expect(d.toTerms(), isNull);
      expect(d.advancedError(null), contains('giảm dần'));
    });

    test('tắt kép thì rút lại xác nhận: bật lại phải xác nhận lại', () {
      final agreed = on.copyWith(compound: true, compoundAgreed: true);
      final off = agreed.copyWith(compound: false);
      final again = off.copyWith(compound: true);

      expect(off.compoundAgreed, isFalse);
      expect(again.compoundAgreed, isFalse);
      expect(again.toTerms(), isNull);
    });

    test('tick xác nhận khi kép đang tắt không có tác dụng gì', () {
      final d = on.copyWith(compoundAgreed: true);

      expect(d.compoundAgreed, isFalse);
      expect(d.toTerms()!.compound, isFalse);
    });

    test(
      'lãi 0%: chẳng gì của tầng nâng cao còn ý nghĩa, không lỗi, không lưu',
      () {
        final d = const InterestDraft().copyWith(compound: true);

        expect(d.advancedError(null), isNull);
        expect(d.toTerms(), isNull);
      },
    );
  });

  group('lãi quá hạn suất riêng (AC-55, AC-56, REQ-3.1, REQ-5.2)', () {
    const on = InterestDraft(rateText: '2', termMonths: 12);

    test('để trống = không có lãi quá hạn riêng; 0 cũng vậy', () {
      for (final text in ['', '0', '0,0000']) {
        final d = on.copyWith(overdueRateText: text);
        expect(d.hasOverdue, isFalse, reason: text);
        expect(d.toTerms()!.overdueRatePpm, isNull, reason: text);
        expect(d.advancedCount, 0, reason: text);
      }
    });

    test('gõ 5 với đơn vị tháng → 50.000 ppm/tháng trong điều khoản', () {
      final d = on.copyWith(overdueRateText: '5');

      final terms = d.toTerms()!;
      expect(terms.overdueRatePpm, 50000);
      expect(terms.overdueRateUnit, InterestRateUnit.month);
      expect(d.advancedCount, 1);
    });

    test('đơn vị của lãi quá hạn ĐỘC LẬP với lãi trong hạn', () {
      final d = on.copyWith(
        overdueRateText: '60',
        overdueUnit: InterestRateUnit.year,
      );

      final terms = d.toTerms()!;
      expect(terms.rateUnit, InterestRateUnit.month);
      expect(terms.overdueRateUnit, InterestRateUnit.year);
      expect(terms.overdueRatePpm, 600000);
    });

    test('quá 4 số thập phân: không hợp lệ, không lưu, lời nói rõ', () {
      final d = on.copyWith(overdueRateText: '5,12345');

      expect(d.overdueInvalid, isTrue);
      expect(d.toTerms(), isNull);
      expect(d.advancedError(null), contains('4 số thập phân'));
    });

    test('đổi mốc sang "từ hạn trả" BỎ lãi quá hạn đã nhập (AC-55)', () {
      final d = on
          .copyWith(overdueRateText: '5')
          .copyWith(startsFrom: InterestStart.dueDate);

      expect(d.overdueRateText, isEmpty);
      expect(d.hasOverdue, isFalse);
      expect(d.toTerms()!.overdueRatePpm, isNull);
    });

    test('đổi mốc về "từ ngày phát sinh" không tự khôi phục lãi quá hạn', () {
      final d = on
          .copyWith(overdueRateText: '5')
          .copyWith(startsFrom: InterestStart.dueDate)
          .copyWith(startsFrom: InterestStart.date);

      expect(d.overdueRateText, isEmpty);
    });

    test('dù dựng trực tiếp tổ hợp mâu thuẫn, toTerms vẫn không bỏ lọt', () {
      const d = InterestDraft(
        rateText: '2',
        termMonths: 12,
        startsFrom: InterestStart.dueDate,
        overdueRateText: '5',
      );

      expect(d.hasOverdue, isFalse);
      expect(d.toTerms()!.overdueRatePpm, isNull);
    });

    test(
      'vượt trần 20%/năm: cảnh báo cho lãi quá hạn, KHÔNG chặn lưu (AC-56)',
      () {
        // Trong hạn 1%/tháng = 12%/năm (dưới trần); quá hạn 2%/tháng = 24%/năm.
        final d = const InterestDraft(
          rateText: '1',
          termMonths: 12,
        ).copyWith(overdueRateText: '2');

        expect(DebtCalc.exceedsCivilRateCap(d.ratePpm!, d.unit), isFalse);
        expect(d.overdueExceedsCap, isTrue);
        expect(d.toTerms(), isNotNull, reason: 'cảnh báo, không chặn');
        expect(d.advancedError(null), isNull);
      },
    );

    test('đúng 20%/năm không phải vượt trần', () {
      final d = on.copyWith(
        overdueRateText: '20',
        overdueUnit: InterestRateUnit.year,
      );
      expect(d.overdueExceedsCap, isFalse);
    });

    test('không có lãi quá hạn riêng thì không có gì để cảnh báo', () {
      expect(on.overdueExceedsCap, isFalse);
    });
  });

  group('mốc lãi từ hạn trả (AC-57, REQ-3.1)', () {
    final fromDue = const InterestDraft(
      rateText: '2',
      termMonths: 12,
    ).copyWith(startsFrom: InterestStart.dueDate);

    test('thiếu hạn trả: nói cần hạn trả, hoặc đổi về từ ngày phát sinh', () {
      final error = fromDue.advancedError(null);

      expect(error, isNotNull);
      expect(error, contains('Hạn trả'));
      expect(error, contains('ngày phát sinh'));
    });

    test('có hạn trả thì hợp lệ', () {
      expect(fromDue.advancedError('2027-01-01'), isNull);
      expect(fromDue.toTerms()!.startsFrom, InterestStart.dueDate);
    });

    test('mốc từ ngày phát sinh không cần hạn trả', () {
      const d = InterestDraft(rateText: '2', termMonths: 12);
      expect(d.advancedError(null), isNull);
    });

    test(
      'lãi 0%: thiếu hạn trả cũng không phải lỗi (không có lãi để tính)',
      () {
        final d = const InterestDraft().copyWith(
          startsFrom: InterestStart.dueDate,
        );
        expect(d.advancedError(null), isNull);
      },
    );
  });

  group('advancedCount và summaryChips (REQ-6, AC-42)', () {
    const on = InterestDraft(rateText: '2', termMonths: 12);

    test('đếm đúng từng mục đang bật', () {
      expect(on.advancedCount, 0);
      expect(on.copyWith(compound: true).advancedCount, 1);
      expect(on.copyWith(overdueRateText: '5').advancedCount, 1);
      expect(on.copyWith(startsFrom: InterestStart.dueDate).advancedCount, 1);
      expect(
        on
            .copyWith(compound: true, compoundAgreed: true)
            .copyWith(overdueRateText: '5')
            .advancedCount,
        2,
      );
      expect(
        on
            .copyWith(compound: true, compoundAgreed: true)
            .copyWith(startsFrom: InterestStart.dueDate)
            .advancedCount,
        2,
        reason: 'kép + từ hạn trả (lãi quá hạn đã bị bỏ)',
      );
    });

    test('chip theo thứ tự cố định, mỗi mục một chip', () {
      final d = on
          .copyWith(compound: true, compoundAgreed: true)
          .copyWith(overdueRateText: '5');

      expect(d.summaryChips(), ['Lãi kép', 'Quá hạn 5%/tháng']);
      expect(on.copyWith(startsFrom: InterestStart.dueDate).summaryChips(), [
        'Tính từ hạn trả',
      ]);
    });

    test('chip ghi lãi quá hạn đúng đơn vị đã nhập, không quy đổi (BR-64)', () {
      final d = on.copyWith(
        overdueRateText: '60',
        overdueUnit: InterestRateUnit.year,
      );
      expect(d.summaryChips(), ['Quá hạn 60%/năm']);
    });

    test('kép chưa xác nhận vẫn hiện chip: thứ đã bật không được ẩn', () {
      expect(on.copyWith(compound: true).summaryChips(), ['Lãi kép']);
    });
  });

  group('fromTerms khứ hồi cho tầng nâng cao (BR-64)', () {
    test(
      'mọi tổ hợp hợp lệ mở lại đúng như đã nhập và lưu lại ra đúng điều khoản',
      () {
        const base = InterestTerms(
          ratePpm: 27800,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 12,
        );
        final all = <InterestTerms>[
          base,
          base.copyWith(method: InterestMethod.fixed),
          base.copyWith(compound: true),
          base.copyWith(startsFrom: InterestStart.dueDate),
          base.copyWith(compound: true, startsFrom: InterestStart.dueDate),
          base.copyWith(
            overdueRatePpm: 50000,
            overdueRateUnit: InterestRateUnit.month,
          ),
          base.copyWith(
            compound: true,
            overdueRatePpm: 600000,
            overdueRateUnit: InterestRateUnit.year,
          ),
        ];

        for (final terms in all) {
          final draft = InterestDraft.fromTerms(terms);
          expect(draft.toTerms(), terms, reason: '$terms');
          expect(draft.advancedError('2027-01-01'), isNull, reason: '$terms');
        }
      },
    );

    test(
      'điều khoản kép đã lưu = đã xác nhận: mở lại không bắt tick lần nữa',
      () {
        final draft = InterestDraft.fromTerms(
          const InterestTerms(
            ratePpm: 20000,
            rateUnit: InterestRateUnit.month,
            method: InterestMethod.declining,
            termMonths: 6,
            compound: true,
          ),
        );

        expect(draft.compoundAgreed, isTrue);
        expect(draft.toTerms(), isNotNull);
      },
    );

    test('lãi quá hạn mở lại đúng đơn vị đã nhập', () {
      final draft = InterestDraft.fromTerms(
        const InterestTerms(
          ratePpm: 20000,
          rateUnit: InterestRateUnit.month,
          method: InterestMethod.declining,
          termMonths: 6,
          overdueRatePpm: 333600,
          overdueRateUnit: InterestRateUnit.year,
        ),
      );

      expect(draft.overdueRateText, '33,36');
      expect(draft.overdueUnit, InterestRateUnit.year);
    });
  });

  group('so sánh bằng nhau tính cả tầng nâng cao', () {
    test('khác ở bất kỳ trường nâng cao nào là khác', () {
      const a = InterestDraft(rateText: '2', termMonths: 12);

      expect(a, const InterestDraft(rateText: '2', termMonths: 12));
      expect(a == a.copyWith(compound: true), isFalse);
      expect(a == a.copyWith(startsFrom: InterestStart.dueDate), isFalse);
      expect(a == a.copyWith(overdueRateText: '5'), isFalse);
      expect(a == a.copyWith(overdueUnit: InterestRateUnit.year), isFalse);
      expect(
        a.copyWith(compound: true) ==
            a.copyWith(compound: true, compoundAgreed: true),
        isFalse,
      );
      expect(
        a.copyWith(compound: true).hashCode,
        isNot(a.copyWith(startsFrom: InterestStart.dueDate).hashCode),
      );
    });
  });

  group('copyWith', () {
    test('clearTerm bỏ kỳ hạn; các trường khác giữ nguyên', () {
      const d = InterestDraft(
        rateText: '2',
        termMonths: 12,
        method: InterestMethod.fixed,
      );
      final cleared = d.copyWith(clearTerm: true);

      expect(cleared.termMonths, isNull);
      expect(cleared.method, InterestMethod.fixed);
      expect(cleared.rateText, '2');
    });

    test('bằng nhau theo giá trị', () {
      expect(
        const InterestDraft(rateText: '2', termMonths: 6),
        const InterestDraft(rateText: '2', termMonths: 6),
      );
      expect(
        const InterestDraft(rateText: '2', termMonths: 6),
        isNot(const InterestDraft(rateText: '2', termMonths: 12)),
      );
    });
  });
}
