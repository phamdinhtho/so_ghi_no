/// The two invisible characters `formatMoney` emits.
///
/// They exist as named constants because writing them literally into a test is a
/// trap: `nbsp` looks exactly like a space and `minus` looks exactly like a
/// hyphen in every editor, so a mismatch produces a failure whose diff appears
/// to compare two identical strings. That happened once while writing these
/// tests, which is why this file exists.
///
/// Built with `String.fromCharCode` rather than a `' '` escape on purpose:
/// an escape sequence can be silently normalised into the real character by an
/// editor, a formatter, or a script that rewrites the file — and then the trap is
/// back with no visible change to the source. A code point cannot be normalised
/// away.
library;

/// U+00A0 NO-BREAK SPACE — sits between the amount and the currency symbol so
/// `đ` never wraps onto its own line.
final String nbsp = String.fromCharCode(0x00A0);

/// U+2212 MINUS SIGN — digit-width, unlike a hyphen, so columns of signed
/// amounts stay aligned.
final String minus = String.fromCharCode(0x2212);

/// `1.250.000` + nbsp + `đ`, the shape every amount is rendered in.
String money(String grouped) => moneyWith(grouped, 'đ');

/// Same, with an explicit currency symbol — for tests that change the currency
/// setting.
String moneyWith(String grouped, String symbol) => '$grouped$nbsp$symbol';

/// A receivable/positive amount as rendered: `+1.250.000 đ`.
String plusMoney(String grouped, {String symbol = 'đ'}) =>
    '+${moneyWith(grouped, symbol)}';

/// A payable/negative amount as rendered: `−1.250.000 đ`.
String minusMoney(String grouped, {String symbol = 'đ'}) =>
    '$minus${moneyWith(grouped, symbol)}';
