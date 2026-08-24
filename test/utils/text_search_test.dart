import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/utils/text_search.dart';

/// `BR-36`, in the one place it is implemented.
///
/// This rule already shipped broken once. The bank picker had its own copy that
/// compared raw strings, so typing "Ngoai" found nothing while "Ngoại thương"
/// sat in the list — and the empty state confidently announced that the app did
/// not support that bank. The lesson is not about diacritics: a rule with two
/// implementations only has to be right once to look right.
void main() {
  group('BR-36 — bỏ dấu ở CẢ HAI phía', () {
    test('AC-OVW-03-02 — typing without dấu finds text with dấu', () {
      // How people actually search on a Vietnamese keyboard.
      expect(matchesSearch('Nguyễn Văn A', 'nguyen van'), isTrue);
      expect(matchesSearch('Phạm Đình Thọ', 'pham dinh'), isTrue);
      expect(matchesSearch('Chị Tư', 'chi tu'), isTrue);
      expect(matchesSearch('Đặng Thị Ưng', 'dang thi ung'), isTrue);
    });

    test('AC-OVW-03-03 — typing WITH dấu finds text saved without it', () {
      // The other direction, and the one that is easy to forget: a name typed
      // without dấu months ago must still be findable by someone spelling it
      // properly today.
      expect(matchesSearch('Nguyen Van A', 'Nguyễn'), isTrue);
      expect(matchesSearch('Pham Dinh Tho', 'Thọ'), isTrue);
    });

    test('exact matches still work', () {
      expect(matchesSearch('Nguyễn Văn A', 'Nguyễn Văn A'), isTrue);
      expect(matchesSearch('Anh Ba', 'Anh Ba'), isTrue);
    });

    test('is case-insensitive', () {
      expect(matchesSearch('Anh Ba', 'ANH'), isTrue);
      expect(matchesSearch('ANH BA', 'anh'), isTrue);
    });

    test('matches in the middle, not only at the start', () {
      expect(matchesSearch('Nguyễn Văn A', 'văn'), isTrue);
      expect(matchesSearch('Nguyễn Văn A', 'van'), isTrue);
    });

    test('does not match unrelated text', () {
      expect(matchesSearch('Anh Ba', 'Chị Tư'), isFalse);
      expect(matchesSearch('Anh Ba', 'zzz'), isFalse);
    });

    test('đ folds to d in both directions', () {
      // `đ` is the one Vietnamese letter that is not a vowel with a mark, and it
      // is the one a hand-written fold table forgets.
      expect(matchesSearch('Đinh', 'dinh'), isTrue);
      expect(matchesSearch('Dinh', 'đinh'), isTrue);
    });
  });

  group('EC-07 — từ khoá rỗng hoặc chỉ có dấu câu', () {
    test('an empty query matches everything', () {
      expect(matchesSearch('Anh Ba', ''), isTrue);
      expect(matchesSearch(null, ''), isTrue);
    });

    test('whitespace-only matches everything', () {
      expect(matchesSearch('Anh Ba', '   '), isTrue);
    });

    test('punctuation-only matches everything', () {
      // A stray keystroke must not empty the list. `asciiFold` drops punctuation,
      // so these fold to nothing and count as "not searching".
      for (final query in ['...', '!!!', '—', ',', '?!']) {
        expect(matchesSearch('Anh Ba', query), isTrue, reason: query);
      }
    });

    test('isBlankQuery agrees with the matcher', () {
      // The screen decides between "no results" and "not filtering" using
      // `isBlankQuery`, while the list is narrowed by `matchesSearch`. If the two
      // disagreed, the empty state and the list would tell different stories.
      for (final query in ['', '  ', '...', '!']) {
        expect(isBlankQuery(query), isTrue, reason: '"$query"');
        expect(matchesSearch('bất kỳ', query), isTrue, reason: '"$query"');
      }
      for (final query in ['a', 'Anh', '1']) {
        expect(isBlankQuery(query), isFalse, reason: '"$query"');
      }
    });
  });

  group('haystack rỗng', () {
    test('null or empty text never matches a real query', () {
      expect(matchesSearch(null, 'anh'), isFalse);
      expect(matchesSearch('', 'anh'), isFalse);
    });
  });

  group('matchesAnySearch', () {
    test('matches when any field matches', () {
      expect(matchesAnySearch(['Anh Ba', '0901234567'], 'anh'), isTrue);
      expect(matchesAnySearch(['Anh Ba', '0901234567'], '0901'), isTrue);
    });

    test('a null field among real ones is skipped, not fatal', () {
      // A contact without a phone number is the common case (`BR-05`).
      expect(matchesAnySearch(['Anh Ba', null], 'anh'), isTrue);
      expect(matchesAnySearch([null, 'Anh Ba'], 'ba'), isTrue);
    });

    test('false when nothing matches', () {
      expect(matchesAnySearch(['Anh Ba', '0901234567'], 'zzz'), isFalse);
    });

    test('a blank query matches even a row with nothing in it', () {
      expect(matchesAnySearch([null, null], ''), isTrue);
    });
  });
}
