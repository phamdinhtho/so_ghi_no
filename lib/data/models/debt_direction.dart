/// Which way a debt points.
///
/// The single most important attribute in this app. The amount on a [Debt] is
/// **always positive** — the direction lives here, never in the sign of the
/// money. See `docs/domain_model.md`.
enum DebtDirection {
  /// Tôi cho người đó vay → họ nợ mình. *Phải thu.*
  lend,

  /// Tôi vay người đó → mình nợ họ. *Phải trả.*
  borrow;

  /// The value stored in sqflite. Stored as text, not an index, so a reordered
  /// enum can't silently reinterpret existing rows.
  String get storageValue => name;

  static DebtDirection fromStorage(String value) => switch (value) {
    'lend' => DebtDirection.lend,
    'borrow' => DebtDirection.borrow,
    _ => throw ArgumentError.value(value, 'value', 'Chiều nợ không hợp lệ'),
  };
}

/// Where a debt stands right now. Derived, never stored — see
/// `docs/adr/0001-debt-and-payment-tables.md`.
enum DebtStatus {
  /// Chưa trả đồng nào.
  open,

  /// Đã trả một phần.
  partial,

  /// Đã tất toán (kể cả khi trả dư).
  settled,
}
