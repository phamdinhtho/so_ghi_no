import 'package:freezed_annotation/freezed_annotation.dart';

part 'payee_account.freezed.dart';

/// The user's **own** bank account — where money comes *in* (`BF-SET-03`).
///
/// The name is chosen to make one mistake harder: not `BankAccount`, which says
/// nothing about whose, but `PayeeAccount` — the party being paid. `BR-25` says
/// the QR always encodes the payee, and the payee is fixed by the debt's
/// direction, not by who is holding the phone. For a `lend` debt the payee is
/// the user, which is why this belongs to settings and not to `Contact`.
///
/// Storing a contact's account would be a different type with a different name,
/// and mixing the two in one field is the fastest route to a reminder that asks
/// the creditor to pay the debtor.
@freezed
abstract class PayeeAccount with _$PayeeAccount {
  const PayeeAccount._();

  const factory PayeeAccount({
    /// NAPAS BIN of the bank, 6 digits. Looked up in `bank_directory.dart`.
    required String bankBin,

    /// Digits and letters only — separators are stripped at the input
    /// (`BF-SET-03` `EC-01`), because the QR payload rejects them.
    required String accountNumber,

    /// Printed beside the QR so the payer can confirm who they are paying
    /// (`BR-26`). Optional in the model on purpose: a row written by an older
    /// build, or one the user skipped, must not make the settings screen
    /// unreadable. The form still asks for it — without a name the text beside
    /// the code loses the part a human can actually verify.
    @Default('') String holderName,
  }) = _PayeeAccount;

  /// Whether this is complete enough to build a QR code from.
  ///
  /// Guards the boundary rather than trusting it: [fromRows] already refuses to
  /// build a half-filled account, so a `false` here means a value was
  /// constructed in code without going through that path.
  bool get isUsable => bankBin.length == 6 && accountNumber.isNotEmpty;

  static const keyBankBin = 'payee_bank_bin';
  static const keyAccountNumber = 'payee_account_number';
  static const keyHolderName = 'payee_holder_name';

  /// Reads the account out of raw settings rows, or returns `null`.
  ///
  /// Returns `null` unless **both** the bank and the account number are present.
  /// A half-configured account is not a state the rest of the app should have to
  /// reason about: `BF-RMD-02` `AF-02` branches on exactly one question — is
  /// there an account or not — and letting a partial value through would turn
  /// that into three questions, one of which produces a QR to nowhere.
  static PayeeAccount? fromRows(Map<String, String?> rows) {
    final bin = rows[keyBankBin];
    final account = rows[keyAccountNumber];
    if (bin == null || bin.isEmpty) return null;
    if (account == null || account.isEmpty) return null;

    return PayeeAccount(
      bankBin: bin,
      accountNumber: account,
      holderName: rows[keyHolderName] ?? '',
    );
  }

  /// The rows that represent [account], including the **empty** rows that clear
  /// a previous value when it is `null`.
  ///
  /// Writing empty strings rather than skipping the keys is the whole point: the
  /// settings table is written key by key with `INSERT OR REPLACE`, so a skipped
  /// key leaves the old value sitting in the database. Deleting the account
  /// would then appear to work and come back on the next launch (`AF-03`).
  static Map<String, String> toRows(PayeeAccount? account) => {
    keyBankBin: account?.bankBin ?? '',
    keyAccountNumber: account?.accountNumber ?? '',
    keyHolderName: account?.holderName ?? '',
  };
}
