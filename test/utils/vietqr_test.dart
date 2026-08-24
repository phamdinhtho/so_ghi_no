import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/utils/vietqr.dart';

/// Tests for the one piece of `BF-RMD-02` that is pure arithmetic on a string,
/// and therefore the one piece that can be proven here rather than on a phone.
///
/// The structure is asserted by **parsing the payload back**, not by comparing
/// against a golden string. A golden pins the output of whatever the builder
/// happened to do the day it was written; a round-trip pins that every length
/// prefix matches the value behind it, which is the failure mode of hand-built
/// TLV and the one that produces a code no bank will read.
void main() {
  group('crc16Ccitt', () {
    test('hits the published check value for CRC-16/CCITT-FALSE', () {
      // The single most valuable assertion in this file. Three plausible wrong
      // implementations — reflected input, initial 0x0000, a final XOR — all
      // return a well-formed 4-character hex string, and all fail here.
      expect(crc16Ccitt('123456789'), '29B1');
    });

    test('is 4 hex chars, zero-padded, for any input', () {
      for (final input in ['', 'A', '0', 'x' * 500, '00020101021138']) {
        final crc = crc16Ccitt(input);
        expect(crc, hasLength(4), reason: 'input of ${input.length} chars');
        expect(crc, matches(RegExp(r'^[0-9A-F]{4}$')));
      }
    });

    test('empty input gives the initial value untouched', () {
      // No bytes consumed means no rounds run, so the result must still be the
      // seed. If this returns 0000 the initial value was never applied.
      expect(crc16Ccitt(''), 'FFFF');
    });

    test('changing one character changes the checksum', () {
      expect(crc16Ccitt('5404400000'), isNot(crc16Ccitt('5404400001')));
    });
  });

  group('buildVietQrPayload — structure', () {
    late Map<String, String> fields;
    late String payload;

    setUp(() {
      payload = buildVietQrPayload(
        bankBin: '970436',
        accountNumber: '1234567890',
        amount: 400000,
        description: 'Trả nợ Anh Ba',
      );
      fields = parseTlv(payload);
    });

    test('round-trips: every length prefix matches its value', () {
      // `parseTlv` throws on a mismatch or on trailing bytes, so reaching this
      // line is itself the assertion. The count guards against a field being
      // swallowed into a neighbour's length, which would still parse cleanly.
      expect(fields.keys, [
        '00', // payload format
        '01', // point of initiation
        '38', // merchant account info
        '53', // currency
        '54', // amount
        '58', // country
        '62', // additional data
        '63', // CRC
      ]);
    });

    test('fields are in ascending ID order with the CRC last', () {
      final ids = fields.keys.toList();
      final sorted = [...ids]..sort();
      expect(ids, sorted, reason: 'EMVCo requires ascending IDs');
      expect(ids.last, '63');
    });

    test('declares EMVCo format 01 and one-time initiation', () {
      expect(fields['00'], '01');
      // "12" not "11": the amount is fixed, so the code is single-use. Marking a
      // fixed-amount code as static (11) is a mismatch a bank app can reject.
      expect(fields['01'], '12');
    });

    test('nests the NAPAS GUID, bank BIN, account and service code', () {
      final merchant = parseTlv(fields['38']!);
      expect(merchant['00'], 'A000000727');
      expect(merchant['02'], 'QRIBFTTA');

      final beneficiary = parseTlv(merchant['01']!);
      expect(beneficiary['00'], '970436');
      expect(beneficiary['01'], '1234567890');
    });

    test('currency is VND and country is VN', () {
      expect(fields['53'], '704');
      expect(fields['58'], 'VN');
    });

    test('CRC covers its own header and validates', () {
      final body = payload.substring(0, payload.length - 4);
      expect(body.endsWith('6304'), isTrue);
      expect(fields['63'], crc16Ccitt(body));
    });
  });

  group('buildVietQrPayload — amount', () {
    test('carries the exact số đồng with no separators or decimals', () {
      // `BR-01`. A grouped "400.000" or a "400000.00" is a different number to
      // every parser downstream.
      final fields = parseTlv(
        buildVietQrPayload(
          bankBin: '970436',
          accountNumber: '1',
          amount: 400000,
        ),
      );
      expect(fields['54'], '400000');
    });

    test('carries the REMAINING amount it is handed, whatever it is', () {
      // `BF-RMD-02` `EC-01` — the costliest bug in this feature is asking for
      // the principal after a partial payment. This function cannot make that
      // mistake for the caller, but it must not round, cap or reinterpret the
      // figure it is given either.
      for (final amount in [1, 999, 400000, 1000000, 123456789]) {
        final fields = parseTlv(
          buildVietQrPayload(
            bankBin: '970436',
            accountNumber: '1',
            amount: amount,
          ),
        );
        expect(fields['54'], '$amount');
      }
    });

    test('refuses zero and negative amounts', () {
      // `BR-15` + `EC-02`: an overpaid debt has a negative remaining and there
      // is nothing to remind. A 0 đồng QR would scan fine and ask for nothing,
      // which looks like success.
      for (final amount in [0, -1, -200000]) {
        expect(
          () => buildVietQrPayload(
            bankBin: '970436',
            accountNumber: '1',
            amount: amount,
          ),
          throwsA(isA<VietQrError>()),
          reason: 'amount $amount',
        );
      }
    });
  });

  group('buildVietQrPayload — mô tả chuyển khoản', () {
    String purposeIn(String? description) {
      final fields = parseTlv(
        buildVietQrPayload(
          bankBin: '970436',
          accountNumber: '1',
          amount: 1000,
          description: description,
        ),
      );
      final additional = fields['62'];
      return additional == null ? '' : parseTlv(additional)['08'] ?? '';
    }

    test('strips Vietnamese diacritics', () {
      // `EC-07` — the user types with dấu, the code carries ASCII, and nobody
      // is asked to type "Tra no" by hand.
      expect(purposeIn('Trả nợ Anh Ba'), 'Tra no Anh Ba');
      expect(purposeIn('Đặng Thị Ưng'), 'Dang Thi Ung');
    });

    test('drops punctuation and collapses the gaps it leaves', () {
      expect(purposeIn('Trả nợ — Anh Ba'), 'Tra no Anh Ba');
      expect(purposeIn('a  ,  b'), 'a b');
    });

    test('truncates to the 25-char EMVCo limit', () {
      final purpose = purposeIn('Tra no khoan vay thang muoi hai nam ngoai');
      expect(purpose.length, lessThanOrEqualTo(25));
      expect(purpose, 'Tra no khoan vay thang');
    });

    test('cuts mid-word rather than lose most of the text', () {
      // A word-boundary cut is only preferable when it is close to the limit.
      // Backing off to the previous space when that space is at character 3
      // would throw away the whole description.
      final purpose = purposeIn('Tra ${'x' * 40}');
      expect(purpose.length, 25);
      expect(purpose.startsWith('Tra xxx'), isTrue);
    });

    test('omits field 62 entirely when there is nothing to say', () {
      for (final description in [null, '', '   ', '!!!', '—']) {
        final fields = parseTlv(
          buildVietQrPayload(
            bankBin: '970436',
            accountNumber: '1',
            amount: 1000,
            description: description,
          ),
        );
        // An empty 62 would be a container declaring a child it does not have.
        expect(fields.containsKey('62'), isFalse, reason: '"$description"');
      }
    });

    test('purposeFor shows the caller exactly what the code will carry', () {
      // `BR-26` in miniature: the sheet prints this, so the user sees the folded
      // ASCII the debtor's bank will show — not the accented text they typed.
      expect(purposeFor('Trả nợ Anh Ba'), 'Tra no Anh Ba');
      expect(purposeFor(null), '');
    });
  });

  group('buildVietQrPayload — dữ liệu vào không hợp lệ', () {
    test('rejects a bank BIN that is not 6 digits', () {
      for (final bin in ['', '97043', '9704366', '97043a', 'abcdef']) {
        expect(
          () => buildVietQrPayload(
            bankBin: bin,
            accountNumber: '1',
            amount: 1000,
          ),
          throwsA(isA<VietQrError>()),
          reason: 'bin "$bin"',
        );
      }
    });

    test('rejects an empty account number', () {
      expect(
        () => buildVietQrPayload(
          bankBin: '970436',
          accountNumber: '',
          amount: 1000,
        ),
        throwsA(isA<VietQrError>()),
      );
    });

    test('rejects separators left in an account number', () {
      // These arrive from copy-paste out of a banking app. They must be stripped
      // at the input; reaching the builder means the input let one through.
      for (final account in ['1234 5678', '1234-5678', '1234.5678']) {
        expect(
          () => buildVietQrPayload(
            bankBin: '970436',
            accountNumber: account,
            amount: 1000,
          ),
          throwsA(isA<VietQrError>()),
          reason: account,
        );
      }
    });

    test('accepts a letters-and-digits account number', () {
      // `BF-SET-03` `EC-02` — some banks issue these, so letters must not be
      // treated as a typo.
      final fields = parseTlv(
        buildVietQrPayload(
          bankBin: '970436',
          accountNumber: 'VNM0012345',
          amount: 1000,
        ),
      );
      expect(parseTlv(parseTlv(fields['38']!)['01']!)['01'], 'VNM0012345');
    });

    test('refuses a value too long for a 2-digit length prefix', () {
      // 100 characters cannot be expressed as "00".."99". Writing the low two
      // digits would produce a payload that parses as a short field and scans
      // as garbage.
      expect(
        () => buildVietQrPayload(
          bankBin: '970436',
          accountNumber: '1' * 100,
          amount: 1000,
        ),
        throwsA(isA<VietQrError>()),
      );
    });
  });

  group('parseTlv', () {
    test('rejects a length that overruns the payload', () {
      expect(() => parseTlv('0099AB'), throwsA(isA<VietQrError>()));
    });

    test('rejects a non-numeric length', () {
      expect(() => parseTlv('00XXvalue'), throwsA(isA<VietQrError>()));
    });

    test('reads a zero-length field', () {
      expect(parseTlv('0000'), {'00': ''});
    });
  });
}
