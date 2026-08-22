/// The currency label the app displays amounts with.
///
/// Changing this changes the **symbol only** (`BR-04`). No stored amount is
/// converted by an exchange rate, and one book never mixes currencies — adding
/// two different currencies into one total is meaningless.
enum Currency {
  vnd('VND', 'đ', 'Việt Nam đồng'),
  // Raw string: a bare '$' starts an interpolation in Dart.
  usd('USD', r'$', 'Đô la Mỹ'),
  eur('EUR', '€', 'Euro'),
  jpy('JPY', '¥', 'Yên Nhật');

  const Currency(this.code, this.symbol, this.label);

  /// Stored in the `settings` table as `AppSettings.currencyCode`.
  final String code;

  /// The display label — the only thing this setting changes (`BR-04`).
  final String symbol;

  final String label;

  static const fallback = Currency.vnd;

  /// Returns [fallback] for anything unrecognised, including `null`.
  ///
  /// Deliberately **does not throw**, unlike `DebtDirection.fromStorage`, and
  /// the difference matters: an unknown `direction` is corrupt *business data*
  /// and must blow up before anything computes money from it, whereas an unknown
  /// `currency_code` is just a label nobody can read. Falling back keeps the app
  /// usable when a newer build has written a code this one doesn't know
  /// (`EC-03`) — the alternative is every amount in the book disappearing behind
  /// an error.
  static Currency fromCode(String? code) {
    if (code == null) return fallback;
    for (final currency in values) {
      if (currency.code == code) return currency;
    }
    return fallback;
  }
}
