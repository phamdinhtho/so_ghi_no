import 'package:flutter_test/flutter_test.dart';
import 'package:so_ghi_no/data/bank_directory.dart';
import 'package:so_ghi_no/utils/vietqr.dart';

/// What these tests can and cannot do is worth being blunt about.
///
/// They **cannot** tell you a BIN is the right BIN for its bank — that fact
/// lives at NAPAS, not in this repo, and no assertion here reaches it. The only
/// verification for that is the one-time scan check in `BF-SET-03`.
///
/// What they **can** catch is every mechanical transcription error: a duplicated
/// BIN (two banks, one code — so one of them silently routes to the other), a
/// digit dropped or added, a stray space, an empty name. Those are the mistakes
/// hand-typing 38 six-digit constants actually produces, and each one would
/// otherwise surface as money arriving somewhere unexpected.
void main() {
  group('bankDirectory integrity', () {
    test('is not empty', () {
      expect(bankDirectory, isNotEmpty);
    });

    test('every BIN is exactly 6 digits', () {
      for (final bank in bankDirectory) {
        expect(
          bank.bin,
          matches(RegExp(r'^\d{6}$')),
          reason: '${bank.shortName} has BIN "${bank.bin}"',
        );
      }
    });

    test('no two banks share a BIN', () {
      // The worst transcription error in the file: the duplicate looks correct
      // in isolation, and one of the two banks quietly routes to the other.
      final seen = <String, String>{};
      for (final bank in bankDirectory) {
        final previous = seen[bank.bin];
        expect(
          previous,
          isNull,
          reason: 'BIN ${bank.bin} on both $previous and ${bank.shortName}',
        );
        seen[bank.bin] = bank.shortName;
      }
    });

    test('no two banks share a short name', () {
      final names = bankDirectory.map((bank) => bank.shortName).toList();
      expect(names.toSet(), hasLength(names.length));
    });

    test('names are non-empty and not padded', () {
      for (final bank in bankDirectory) {
        expect(bank.shortName, isNotEmpty);
        expect(bank.fullName, isNotEmpty);
        expect(bank.shortName.trim(), bank.shortName, reason: bank.shortName);
        expect(bank.fullName.trim(), bank.fullName, reason: bank.shortName);
      }
    });

    test('every BIN in the catalogue builds a valid payload', () {
      // Ties the two files together: a BIN this catalogue offers but the payload
      // builder rejects would be a row the user can pick and then never use.
      for (final bank in bankDirectory) {
        expect(
          () => buildVietQrPayload(
            bankBin: bank.bin,
            accountNumber: '1234567890',
            amount: 400000,
          ),
          returnsNormally,
          reason: bank.shortName,
        );
      }
    });
  });

  group('bankForBin', () {
    test('finds a bank by its code', () {
      expect(bankForBin('970436')?.shortName, 'Vietcombank');
    });

    test('returns null for an unknown code instead of throwing', () {
      // A BIN written by a newer build, or one whose bank was later removed,
      // must not crash the settings screen — it shows the raw code and asks the
      // user to pick again.
      expect(bankForBin('000000'), isNull);
      expect(bankForBin(''), isNull);
      expect(bankForBin(null), isNull);
    });
  });

  group('searchBanks', () {
    test('empty query returns the whole catalogue in order', () {
      expect(searchBanks(''), bankDirectory);
      expect(searchBanks('   '), bankDirectory);
    });

    test('matches the short name, case-insensitively', () {
      expect(
        searchBanks('vietcom').map((bank) => bank.bin),
        contains('970436'),
      );
      expect(searchBanks('ACB').map((bank) => bank.shortName), contains('ACB'));
    });

    test('matches the full legal name', () {
      // Someone reading the long name off a card should find the row without
      // knowing the nickname.
      expect(
        searchBanks('Ngoại thương').map((bank) => bank.shortName),
        contains('Vietcombank'),
      );
    });

    test('matches a name typed WITHOUT diacritics', () {
      // Found on an emulator, not here: typing "Ngoai" returned nothing and the
      // empty state announced that the app does not support Vietcombank. The
      // original test searched "Ngoại thương" with its dấu intact and passed,
      // which is the whole problem — nobody searches that way.
      expect(
        searchBanks('Ngoai').map((bank) => bank.shortName),
        contains('Vietcombank'),
      );
      expect(
        searchBanks('ngoai thuong').map((bank) => bank.shortName),
        contains('Vietcombank'),
      );
      expect(
        searchBanks('Quan doi').map((bank) => bank.shortName),
        contains('MB Bank'),
      );
      expect(
        searchBanks('sai gon ha noi').map((bank) => bank.shortName),
        contains('SHB'),
      );
    });

    test('still matches when the diacritics ARE typed', () {
      expect(
        searchBanks('Quân đội').map((bank) => bank.shortName),
        contains('MB Bank'),
      );
    });

    test('matches a pasted BIN', () {
      expect(searchBanks('970422').single.shortName, 'MB Bank');
    });

    test('returns empty for a bank that is not in the subset', () {
      // `BF-RMD-02` `AF-01`: the catalogue is deliberately partial, and the UI
      // must be able to say so rather than leave the user hunting.
      expect(searchBanks('zzzz-no-such-bank'), isEmpty);
    });
  });
}
