/// Matching a user's typed query against text in the app — `BR-36`.
///
/// One implementation, on purpose. `BR-36` is a project-wide rule, so it needs a
/// project-wide home: the bank picker had its own copy of this logic for exactly
/// one day, and that copy was **wrong** — it compared raw strings, so typing
/// "Ngoai" found nothing while "Ngoại thương" sat in the list. The bug is not
/// interesting; what is interesting is that a rule with two implementations only
/// has to be right once to look right.
library;

import 'ascii_fold.dart';

/// Whether [haystack] matches what the user typed in [query].
///
/// Matches with diacritics **folded on both sides**, so "nguyen" finds "Nguyễn"
/// *and* "Nguyễn" finds "Nguyen". Both directions matter: the first is how people
/// search on a Vietnamese keyboard, the second is what happens when a name was
/// saved without dấu and the user types it properly.
///
/// A `null` or empty [haystack] never matches anything. An empty — or
/// punctuation-only — [query] matches **everything**, which is `EC-07`: a query
/// with no letters in it is not a query, and returning nothing for it would empty
/// the list for a stray keystroke.
bool matchesSearch(String? haystack, String query) {
  if (isBlankQuery(query)) return true;
  if (haystack == null || haystack.isEmpty) return false;

  final needle = query.trim().toLowerCase();
  final folded = asciiFold(needle);

  final lower = haystack.toLowerCase();
  return lower.contains(needle) || asciiFold(lower).contains(folded);
}

/// Whether **any** of [haystacks] matches [query].
///
/// For rows searchable by more than one field — a contact by name or by phone.
/// Written as a helper rather than repeated `||` chains so a new searchable field
/// is added in one place, and so an empty query short-circuits once instead of
/// per field.
bool matchesAnySearch(Iterable<String?> haystacks, String query) {
  if (isBlankQuery(query)) return true;
  for (final haystack in haystacks) {
    if (matchesSearch(haystack, query)) return true;
  }
  return false;
}

/// Whether [query] should be treated as no query at all — `EC-07`.
///
/// True for empty, whitespace-only, and **punctuation-only** input. That last
/// case is the one worth naming: `asciiFold` drops punctuation, so "..." folds
/// to nothing, and treating it as a real query would empty the list for a stray
/// keystroke.
///
/// Public so a screen can ask the same question the matcher asks — deciding
/// between "no results" and "not filtering" has to use one definition, or the
/// empty state and the list disagree.
bool isBlankQuery(String query) => asciiFold(query.trim()).isEmpty;
