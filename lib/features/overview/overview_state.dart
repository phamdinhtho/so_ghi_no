/// Which of four genuinely different situations the book is in.
///
/// These exist because three of them can all show **0 đ** as the net balance,
/// and telling the user the same sentence in all three is wrong in a way that
/// costs trust:
///
/// - an empty book means "you haven't started"
/// - a fully-settled book means "you're square, and the history is still here"
/// - a netted-out book means "you owe and are owed the same amount, and both
///   debts are still live" (`BR-21`)
///
/// Reusing the first-run copy for the third case tells someone with two live
/// 5-million debts that they have nothing outstanding.
enum OverviewState {
  /// No debts have ever been recorded. May still have contacts.
  emptyBook,

  /// Debts exist, all settled. Nothing outstanding, but there is history.
  allSettled,

  /// Both directions outstanding and cancelling out exactly. Net is 0, but two
  /// live debts are hiding behind it.
  nettedToZero,

  /// The ordinary case: something is outstanding, in one or both directions.
  outstanding,
}

/// Picks the state from figures that are **already computed**.
///
/// A pure function on purpose — no money arithmetic happens here, it only
/// compares. That makes every branch directly unit-testable without a widget,
/// which matters because the branches are wording decisions and wording is what
/// regresses silently.
OverviewState classifyOverview({
  required int debtCount,
  required int receivable,
  required int payable,
}) {
  if (debtCount == 0) return OverviewState.emptyBook;
  if (receivable == 0 && payable == 0) return OverviewState.allSettled;
  if (receivable == payable) return OverviewState.nettedToZero;
  return OverviewState.outstanding;
}
