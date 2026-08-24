import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/models/app_settings.dart';
import 'package:so_ghi_no/data/models/payee_account.dart';

/// The settings table is a key/value store written with `INSERT OR REPLACE`, one
/// key at a time. That makes it pleasant to extend — a new setting needs no
/// migration at all — and it hides exactly one trap, which these tests exist to
/// pin down: **a key that is never written keeps its old value.**
///
/// So clearing the payee account cannot be done by leaving those keys out of the
/// write. It looks like it worked, the screen goes blank, and the account is back
/// on the next launch. Nothing throws and no other test notices.
void main() {
  group('PayeeAccount.fromRows', () {
    test('reads a complete account', () {
      final account = PayeeAccount.fromRows({
        PayeeAccount.keyBankBin: '970436',
        PayeeAccount.keyAccountNumber: '1234567890',
        PayeeAccount.keyHolderName: 'Phạm Đình Thọ',
      });

      expect(account?.bankBin, '970436');
      expect(account?.accountNumber, '1234567890');
      expect(account?.holderName, 'Phạm Đình Thọ');
      expect(account?.isUsable, isTrue);
    });

    test('is null when the bank is missing or empty', () {
      for (final bin in [null, '']) {
        expect(
          PayeeAccount.fromRows({
            PayeeAccount.keyBankBin: bin,
            PayeeAccount.keyAccountNumber: '1234567890',
          }),
          isNull,
          reason: 'bin "$bin"',
        );
      }
    });

    test('is null when the account number is missing or empty', () {
      for (final account in [null, '']) {
        expect(
          PayeeAccount.fromRows({
            PayeeAccount.keyBankBin: '970436',
            PayeeAccount.keyAccountNumber: account,
          }),
          isNull,
          reason: 'account "$account"',
        );
      }
    });

    test('is null for a table with no payee keys at all', () {
      // Every book written before this feature existed. Reading one must produce
      // "no account", not a crash and not a half-built value.
      expect(PayeeAccount.fromRows({}), isNull);
    });

    test('tolerates a missing holder name', () {
      // Deliberately not required: an older row, or a user who skipped the
      // field, must not make the whole account unreadable. The form asks for it;
      // the model does not depend on it.
      final account = PayeeAccount.fromRows({
        PayeeAccount.keyBankBin: '970436',
        PayeeAccount.keyAccountNumber: '1234567890',
      });

      expect(account, isNotNull);
      expect(account!.holderName, '');
      expect(account.isUsable, isTrue);
    });
  });

  group('PayeeAccount.toRows', () {
    test('writes all three keys for an account', () {
      final rows = PayeeAccount.toRows(
        const PayeeAccount(
          bankBin: '970422',
          accountNumber: '999',
          holderName: 'A',
        ),
      );

      expect(rows[PayeeAccount.keyBankBin], '970422');
      expect(rows[PayeeAccount.keyAccountNumber], '999');
      expect(rows[PayeeAccount.keyHolderName], 'A');
    });

    test('writes EMPTY rows for null instead of omitting the keys', () {
      // The assertion this whole file is here for. `INSERT OR REPLACE` per key
      // means an omitted key survives, so omitting these would make `AF-03`
      // (delete the account) a no-op that looks like a success.
      final rows = PayeeAccount.toRows(null);

      expect(
        rows.keys,
        containsAll([
          PayeeAccount.keyBankBin,
          PayeeAccount.keyAccountNumber,
          PayeeAccount.keyHolderName,
        ]),
      );
      expect(rows.values, everyElement(''));
    });
  });

  group('AppSettings round trip', () {
    test('carries the payee account through rows and back', () {
      const settings = AppSettings(
        themeMode: ThemeMode.dark,
        currencyCode: 'VND',
        payee: PayeeAccount(
          bankBin: '970436',
          accountNumber: '1234567890',
          holderName: 'Phạm Đình Thọ',
        ),
      );

      final restored = AppSettings.fromRows(settings.toRows());

      expect(restored, settings);
    });

    test('a cleared account round-trips as still cleared', () {
      // The full loop of `AF-03`: save with no account, read it back, and the
      // account must still be gone.
      const settings = AppSettings(currencyCode: 'VND');
      final restored = AppSettings.fromRows(settings.toRows());

      expect(restored.payee, isNull);
      expect(restored, settings);
    });

    test('clearing overwrites a previously saved account', () {
      // Simulates the real sequence against a table that keeps whatever it was
      // last told: save an account, then save without one, applying each write
      // over the accumulated rows the way the database does.
      final table = <String, String?>{};

      void save(AppSettings settings) => table.addAll(settings.toRows());

      save(
        const AppSettings(
          payee: PayeeAccount(bankBin: '970436', accountNumber: '1234567890'),
        ),
      );
      expect(AppSettings.fromRows(table).payee, isNotNull);

      save(const AppSettings());
      expect(AppSettings.fromRows(table).payee, isNull);
    });

    test('leaves the other settings alone', () {
      const settings = AppSettings(
        themeMode: ThemeMode.light,
        payee: PayeeAccount(bankBin: '970436', accountNumber: '1'),
      );
      final restored = AppSettings.fromRows(settings.toRows());

      expect(restored.themeMode, ThemeMode.light);
      expect(restored.currencyCode, 'VND');
    });
  });

  group('isUsable', () {
    test('rejects a bank code of the wrong length', () {
      // Only reachable by constructing the value in code — `fromRows` cannot
      // produce it. Guarding the boundary anyway, because the caller that skips
      // `fromRows` is the one that will build a QR to nowhere.
      expect(
        const PayeeAccount(bankBin: '97043', accountNumber: '1').isUsable,
        isFalse,
      );
    });

    test('rejects an empty account number', () {
      expect(
        const PayeeAccount(bankBin: '970436', accountNumber: '').isUsable,
        isFalse,
      );
    });
  });
}
