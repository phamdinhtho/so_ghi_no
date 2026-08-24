/// Builds the VietQR / NAPAS 247 payload string that a bank app reads when it
/// scans a transfer QR code.
///
/// **Entirely local computation.** The payload is a string assembled from values
/// the user already typed, with a checksum on the end — there is no lookup, no
/// registration, no call to NAPAS or to any bank. That is why `BF-RMD-02` needs
/// no network access and why `ADR-0003` survives this feature intact (`BR-27`).
///
/// ## Format
///
/// EMVCo "Merchant-Presented Mode" TLV: every field is a 2-character ID, a
/// 2-digit length, then the value. Fields nest — `38` contains a whole TLV
/// document of its own. Ascending ID order, and `63` (the CRC) last, always.
///
/// ```
/// 00 02 01            Payload Format Indicator
/// 01 02 12            Point of Initiation — 12 = one-time (an amount is fixed)
/// 38 ..               Merchant Account Information
///    00 10 A000000727    NAPAS GUID
///    01 ..               Beneficiary
///       00 06 970436        bank BIN
///       01 .. 1234567890    account number
///    02 08 QRIBFTTA      service: transfer to account
/// 53 03 704           currency — VND
/// 54 .. 400000        amount, đồng, no decimal separator
/// 58 02 VN            country
/// 62 ..               Additional data
///    08 .. TRA NO ANH BA   purpose of transaction
/// 63 04 A1B2          CRC-16/CCITT-FALSE over everything above, incl. "6304"
/// ```
///
/// ## What this file can and cannot prove
///
/// The structure and the checksum are verified by unit test, including the
/// published CRC-16/CCITT-FALSE check value and a full round-trip parse that
/// catches wrong length prefixes — the bug class hand-built TLV always has and
/// no eyeball ever finds.
///
/// What no test here can prove is that a **real bank app** accepts the result,
/// because that needs a phone, a camera and a real account. The mitigation is
/// `BR-26`: every value in the code is also printed as text beside it, so a QR
/// that fails to scan degrades to a slip someone can read and type — not to a
/// lost payment.
library;

import 'ascii_fold.dart';

/// NAPAS's registered EMVCo application identifier. Fixed by the scheme.
const _napasGuid = 'A000000727';

/// Service code for an inter-bank transfer to an **account number**.
///
/// The card-number variant is `QRIBFTTC`. Using it here would encode the account
/// number in a field the receiving bank reads as a card number, which fails at
/// the bank rather than in this app.
const _serviceTransferToAccount = 'QRIBFTTA';

/// ISO 4217 numeric code for VND. `BR-04` — the book has exactly one currency.
const _currencyVnd = '704';

const _countryVn = 'VN';

/// EMVCo caps "Purpose of Transaction" at 25 characters.
///
/// Cutting to fit is correct here: a truncated description still identifies the
/// payment, while a payload that overruns the field is rejected whole.
const int purposeMaxLength = 25;

/// A payload that could not be built, with a reason meant for a developer —
/// never surfaced to the user, because every case is something the UI must have
/// prevented first.
class VietQrError implements Exception {
  const VietQrError(this.message);

  final String message;

  @override
  String toString() => 'VietQrError: $message';
}

/// Assembles the payload for a transfer of [amount] đồng into [accountNumber]
/// at the bank identified by [bankBin].
///
/// [amount] is the sum being asked for — for a reminder that is the debt's
/// **remaining** balance, never its principal (`BR-14`, `BF-RMD-02` `EC-01`).
/// Computing it is `debt_calc.dart`'s job; this function only formats what it is
/// handed (Rule 2).
///
/// [description] is folded to ASCII and truncated; pass the human text and let
/// this handle it (`EC-07`).
String buildVietQrPayload({
  required String bankBin,
  required String accountNumber,
  required int amount,
  String? description,
}) {
  if (bankBin.length != 6 || !_isAllDigits(bankBin)) {
    throw VietQrError('bankBin must be 6 digits, got "$bankBin"');
  }
  if (accountNumber.isEmpty) {
    throw VietQrError('accountNumber is empty');
  }
  if (!_isAlphanumeric(accountNumber)) {
    // Some banks issue alphanumeric account identifiers, so letters are fine —
    // separators are not, and they arrive constantly from copy-paste. Stripping
    // them belongs at the input, so reaching here means the input let one past.
    throw VietQrError('accountNumber has non-alphanumeric characters');
  }
  if (amount <= 0) {
    // `BR-15`: an overpaid debt has a negative remaining, and `BF-RMD-02`
    // `EC-02` says there is nothing to remind. A QR for 0 đồng would be a valid
    // code asking for nothing — worse than no code, because it looks like it
    // worked.
    throw VietQrError('amount must be positive, got $amount');
  }

  final beneficiary = _tlv('00', bankBin) + _tlv('01', accountNumber);
  final merchantAccount =
      _tlv('00', _napasGuid) +
      _tlv('01', beneficiary) +
      _tlv('02', _serviceTransferToAccount);

  final purpose = purposeFor(description);

  final body =
      _tlv('00', '01') +
      _tlv('01', '12') +
      _tlv('38', merchantAccount) +
      _tlv('53', _currencyVnd) +
      _tlv('54', '$amount') +
      _tlv('58', _countryVn) +
      (purpose.isEmpty ? '' : _tlv('62', _tlv('08', purpose)));

  // The CRC covers its own ID and length — "6304" is part of what is summed.
  final withCrcHeader = '${body}6304';
  return withCrcHeader + crc16Ccitt(withCrcHeader);
}

/// The ASCII, length-capped transfer description that goes inside the code.
///
/// Public so the reminder sheet can show the user *exactly* what the debtor's
/// bank will display, rather than the pre-fold text. Seeing "TRA NO ANH BA"
/// where they typed "Trả nợ — Anh Ba" is the point: nothing is hidden.
String purposeFor(String? description) {
  final folded = asciiFold(description ?? '');
  if (folded.length <= purposeMaxLength) return folded;
  // Cut on a word boundary when one is close enough, so the result reads as a
  // shortened phrase instead of a word sliced mid-syllable.
  final hard = folded.substring(0, purposeMaxLength);
  final lastSpace = hard.lastIndexOf(' ');
  return (lastSpace >= purposeMaxLength - 8
          ? hard.substring(0, lastSpace)
          : hard)
      .trimRight();
}

/// One TLV field: 2-char [id], 2-digit length, then [value].
String _tlv(String id, String value) {
  if (value.length > 99) {
    // The length prefix is two digits, so 100 characters cannot be expressed.
    // Silently writing "00" would produce a payload that parses as an empty
    // field and scans as garbage.
    throw VietQrError('field $id is ${value.length} chars, max 99');
  }
  return '$id${value.length.toString().padLeft(2, '0')}$value';
}

/// CRC-16/CCITT-FALSE — polynomial `0x1021`, initial value `0xFFFF`, no input or
/// output reflection, no final XOR. Returned as 4 uppercase hex characters.
///
/// This is the variant NAPAS specifies, and it is easy to implement three wrong
/// ways: reflected input (that is CRC-16/ARC), initial `0x0000` (CRC-16/XMODEM),
/// or a final XOR. All three produce a plausible 4-character hex string that
/// every bank app rejects. The test pins the published check value for this
/// variant, `CRC("123456789") == 0x29B1`, which none of the wrong variants hit.
String crc16Ccitt(String input) {
  var crc = 0xFFFF;

  for (final byte in input.codeUnits) {
    crc ^= (byte & 0xFF) << 8;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) : (crc << 1);
      // Dart ints are 64-bit, so the shift does not wrap on its own the way a
      // uint16 would. Masking every round is what keeps this a 16-bit CRC.
      crc &= 0xFFFF;
    }
  }

  return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
}

/// Splits a TLV document into `id -> value`, one level deep.
///
/// Written for tests, and kept in the library rather than beside them on
/// purpose: it is the only way to assert that a length prefix matches the value
/// it introduces. A builder checked only against a golden string passes just as
/// happily when both the builder and the golden are wrong together.
Map<String, String> parseTlv(String payload) {
  final fields = <String, String>{};
  var index = 0;

  while (index + 4 <= payload.length) {
    final id = payload.substring(index, index + 2);
    final length = int.tryParse(payload.substring(index + 2, index + 4));
    if (length == null) {
      throw VietQrError('bad length at offset ${index + 2} in "$payload"');
    }
    final start = index + 4;
    final end = start + length;
    if (end > payload.length) {
      throw VietQrError(
        'field $id claims $length chars but only '
        '${payload.length - start} remain',
      );
    }
    fields[id] = payload.substring(start, end);
    index = end;
  }

  if (index != payload.length) {
    throw VietQrError('${payload.length - index} trailing chars in "$payload"');
  }
  return fields;
}

bool _isAllDigits(String value) =>
    value.isNotEmpty && value.codeUnits.every((c) => c >= 0x30 && c <= 0x39);

bool _isAlphanumeric(String value) => value.codeUnits.every(
  (c) =>
      (c >= 0x30 && c <= 0x39) ||
      (c >= 0x41 && c <= 0x5A) ||
      (c >= 0x61 && c <= 0x7A),
);
