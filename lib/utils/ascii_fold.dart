/// Folds Vietnamese text down to bare ASCII letters.
///
/// Exists for one job: the transfer description carried inside a VietQR payload.
/// That field travels through NAPAS and a bank's own systems, and neither
/// guarantees anything beyond ASCII — a description with dấu can arrive mangled
/// or make the whole code unreadable.
///
/// This is deliberately **not** applied to what the user sees. The reminder sheet
/// prints their text with full diacritics (`BF-RMD-02` `EC-07`); only the copy
/// going inside the QR is folded. Making the user type "Tra no Nguyen Van A" is
/// solving a machine's problem with the user's fingers.
library;

/// Vietnamese letters that a plain `String` has no way to decompose.
///
/// Dart has no Unicode normalisation in the core library, so there is no
/// `NFD`-then-strip-marks route available. Spelling the table out is the honest
/// option, and it is finite: Vietnamese has exactly these.
const Map<String, String> _vietnamese = {
  'à': 'a',
  'á': 'a',
  'ả': 'a',
  'ã': 'a',
  'ạ': 'a',
  'ă': 'a',
  'ằ': 'a',
  'ắ': 'a',
  'ẳ': 'a',
  'ẵ': 'a',
  'ặ': 'a',
  'â': 'a',
  'ầ': 'a',
  'ấ': 'a',
  'ẩ': 'a',
  'ẫ': 'a',
  'ậ': 'a',
  'è': 'e',
  'é': 'e',
  'ẻ': 'e',
  'ẽ': 'e',
  'ẹ': 'e',
  'ê': 'e',
  'ề': 'e',
  'ế': 'e',
  'ể': 'e',
  'ễ': 'e',
  'ệ': 'e',
  'ì': 'i',
  'í': 'i',
  'ỉ': 'i',
  'ĩ': 'i',
  'ị': 'i',
  'ò': 'o',
  'ó': 'o',
  'ỏ': 'o',
  'õ': 'o',
  'ọ': 'o',
  'ô': 'o',
  'ồ': 'o',
  'ố': 'o',
  'ổ': 'o',
  'ỗ': 'o',
  'ộ': 'o',
  'ơ': 'o',
  'ờ': 'o',
  'ớ': 'o',
  'ở': 'o',
  'ỡ': 'o',
  'ợ': 'o',
  'ù': 'u',
  'ú': 'u',
  'ủ': 'u',
  'ũ': 'u',
  'ụ': 'u',
  'ư': 'u',
  'ừ': 'u',
  'ứ': 'u',
  'ử': 'u',
  'ữ': 'u',
  'ự': 'u',
  'ỳ': 'y',
  'ý': 'y',
  'ỷ': 'y',
  'ỹ': 'y',
  'ỵ': 'y',
  'đ': 'd',
};

/// Maps every accented Vietnamese character to its bare letter, both cases.
///
/// Built once at first use rather than written out twice: an uppercase table
/// maintained by hand beside a lowercase one is a table that will drift.
final Map<String, String> _folds = {
  for (final entry in _vietnamese.entries) ...{
    entry.key: entry.value,
    entry.key.toUpperCase(): entry.value.toUpperCase(),
  },
};

/// Returns [input] with Vietnamese diacritics removed and everything that is
/// not a letter, digit or space dropped, collapsed to single spaces and trimmed.
///
/// Punctuation goes because a transfer description is not prose — it is a string
/// a bank teller's system will show back to the user, and characters outside
/// `[A-Za-z0-9 ]` are exactly what different banks disagree about.
String asciiFold(String input) {
  final out = StringBuffer();
  var pendingSpace = false;

  for (final char in input.characters) {
    final folded = _folds[char] ?? char;

    if (folded == ' ') {
      // Held rather than written, so runs of spaces — and runs created by
      // dropping punctuation — collapse instead of piling up.
      pendingSpace = out.isNotEmpty;
      continue;
    }

    if (!_isAsciiAlphanumeric(folded)) continue;

    if (pendingSpace) {
      out.write(' ');
      pendingSpace = false;
    }
    out.write(folded);
  }

  return out.toString();
}

bool _isAsciiAlphanumeric(String value) {
  if (value.length != 1) return false;
  final code = value.codeUnitAt(0);
  return (code >= 0x30 && code <= 0x39) || // 0-9
      (code >= 0x41 && code <= 0x5A) || // A-Z
      (code >= 0x61 && code <= 0x7A); // a-z
}

/// Minimal grapheme walk over a `String`.
///
/// `String.split('')` would split surrogate pairs, and every character this file
/// folds is in the BMP — but a name can contain an emoji, and splitting one in
/// half produces two lone surrogates that then fail the ASCII test in a way that
/// depends on where they landed. Iterating runes keeps that from mattering.
extension _Graphemes on String {
  Iterable<String> get characters => runes.map(String.fromCharCode);
}
