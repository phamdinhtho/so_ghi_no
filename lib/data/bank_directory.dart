/// The in-app catalogue of Vietnamese banks and their NAPAS BIN codes.
///
/// Bundled, never fetched (`BR-28`). The accepted cost is that a new bank, or a
/// changed BIN, needs an app update; the alternative is a network call in an app
/// whose whole architecture exists to not have one (`ADR-0003`).
///
/// ## ⚠️ These BIN codes are the least trustworthy data in the repo
///
/// Everything else in this app is either computed from what the user typed or
/// verified by a test. A BIN is neither: it is a six-digit constant that is
/// **correct or incorrect**, and nothing inside this repo can tell which. A unit
/// test can only confirm the digits match what this file says.
///
/// And a wrong BIN is not a harmless failure. It routes to the wrong bank, where
/// the transfer either bounces — fine — or, much worse, lands on a **different
/// person holding the same account number** at that other bank.
///
/// Two things contain that risk, and both are load-bearing:
///
/// 1. **`BR-26`** — the bank name, account number and holder name are printed as
///    text beside every QR code. A reader can see "Vietcombank" and check it.
/// 2. **The one-time scan check in `BF-SET-03`.** After the user enters their
///    account, the app shows them the finished QR and asks them to scan it with
///    their **own** banking app. That app resolves the BIN and shows which bank
///    and which account holder it found. If it names the wrong bank, this BIN is
///    wrong — and the user finds out while sending zero đồng to nobody, instead
///    of after telling someone to pay.
///
/// That check is not a nicety. It is the only verification that exists for this
/// file, so any UI built on this catalogue must keep it.
///
/// The list is deliberately a **subset**: banks common enough to be worth the
/// risk of transcribing. `BF-RMD-02` `AF-01` covers not finding yours — it says
/// so plainly rather than letting the user hunt.
library;

import '../utils/ascii_fold.dart';

/// One bank in the catalogue.
///
/// A plain class, not `@freezed`, and that is a considered exception to Rule 8
/// rather than a shortcut: these are compile-time constants that are never
/// copied, never mutated and never compared by value — lookups go through [bin].
/// `freezed` would generate `copyWith`, `==`, `hashCode` and `toString` that
/// nothing calls, on a type whose entire population is written out below.
class Bank {
  const Bank({
    required this.bin,
    required this.shortName,
    required this.fullName,
  });

  /// The 6-digit NAPAS acquirer ID that goes into the QR payload.
  final String bin;

  /// What people actually call it — "Vietcombank", not its legal name.
  final String shortName;

  /// The full registered name, shown as the second line so someone who only
  /// knows the long name off their card can still find the right row.
  final String fullName;

  /// Whether this bank matches a search box's [query].
  ///
  /// Matches either name or the BIN, case-insensitively and **ignoring
  /// diacritics on both sides**.
  ///
  /// That last part is not a nicety. The first version compared the raw strings,
  /// so typing "Ngoai" — which is how most people search on a Vietnamese
  /// keyboard — found nothing, because the catalogue spells it "Ngoại thương".
  /// And the empty state then said "app chưa hỗ trợ ngân hàng này" about a bank
  /// sitting in the list: a confidently worded empty state turns a matching bug
  /// into a lie. The unit test missed it by searching with the diacritics
  /// present; only typing on a real keyboard found it.
  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;

    final folded = asciiFold(needle);
    bool hit(String field) {
      final lower = field.toLowerCase();
      return lower.contains(needle) ||
          (folded.isNotEmpty && asciiFold(lower).contains(folded));
    }

    return hit(shortName) || hit(fullName) || bin.contains(needle);
  }
}

/// Banks in rough order of how many people hold an account, so the common case
/// is near the top of an unfiltered list.
const List<Bank> bankDirectory = [
  Bank(
    bin: '970436',
    shortName: 'Vietcombank',
    fullName: 'Ngân hàng TMCP Ngoại thương Việt Nam',
  ),
  Bank(
    bin: '970422',
    shortName: 'MB Bank',
    fullName: 'Ngân hàng TMCP Quân đội',
  ),
  Bank(
    bin: '970415',
    shortName: 'VietinBank',
    fullName: 'Ngân hàng TMCP Công thương Việt Nam',
  ),
  Bank(
    bin: '970418',
    shortName: 'BIDV',
    fullName: 'Ngân hàng TMCP Đầu tư và Phát triển Việt Nam',
  ),
  Bank(
    bin: '970405',
    shortName: 'Agribank',
    fullName: 'Ngân hàng Nông nghiệp và Phát triển Nông thôn Việt Nam',
  ),
  Bank(
    bin: '970407',
    shortName: 'Techcombank',
    fullName: 'Ngân hàng TMCP Kỹ thương Việt Nam',
  ),
  Bank(bin: '970416', shortName: 'ACB', fullName: 'Ngân hàng TMCP Á Châu'),
  Bank(
    bin: '970432',
    shortName: 'VPBank',
    fullName: 'Ngân hàng TMCP Việt Nam Thịnh vượng',
  ),
  Bank(
    bin: '970423',
    shortName: 'TPBank',
    fullName: 'Ngân hàng TMCP Tiên Phong',
  ),
  Bank(
    bin: '970403',
    shortName: 'Sacombank',
    fullName: 'Ngân hàng TMCP Sài Gòn Thương Tín',
  ),
  Bank(
    bin: '970441',
    shortName: 'VIB',
    fullName: 'Ngân hàng TMCP Quốc tế Việt Nam',
  ),
  Bank(
    bin: '970426',
    shortName: 'MSB',
    fullName: 'Ngân hàng TMCP Hàng hải Việt Nam',
  ),
  Bank(
    bin: '970443',
    shortName: 'SHB',
    fullName: 'Ngân hàng TMCP Sài Gòn - Hà Nội',
  ),
  Bank(
    bin: '970437',
    shortName: 'HDBank',
    fullName: 'Ngân hàng TMCP Phát triển TP. Hồ Chí Minh',
  ),
  Bank(bin: '970448', shortName: 'OCB', fullName: 'Ngân hàng TMCP Phương Đông'),
  Bank(
    bin: '970431',
    shortName: 'Eximbank',
    fullName: 'Ngân hàng TMCP Xuất Nhập khẩu Việt Nam',
  ),
  Bank(
    bin: '970449',
    shortName: 'LPBank',
    fullName: 'Ngân hàng TMCP Lộc Phát Việt Nam',
  ),
  Bank(
    bin: '970440',
    shortName: 'SeABank',
    fullName: 'Ngân hàng TMCP Đông Nam Á',
  ),
  Bank(bin: '970425', shortName: 'ABBANK', fullName: 'Ngân hàng TMCP An Bình'),
  Bank(
    bin: '970428',
    shortName: 'Nam A Bank',
    fullName: 'Ngân hàng TMCP Nam Á',
  ),
  Bank(bin: '970409', shortName: 'BacA Bank', fullName: 'Ngân hàng TMCP Bắc Á'),
  Bank(
    bin: '970412',
    shortName: 'PVcomBank',
    fullName: 'Ngân hàng TMCP Đại Chúng Việt Nam',
  ),
  Bank(
    bin: '970427',
    shortName: 'VietABank',
    fullName: 'Ngân hàng TMCP Việt Á',
  ),
  Bank(
    bin: '970438',
    shortName: 'BaoViet Bank',
    fullName: 'Ngân hàng TMCP Bảo Việt',
  ),
  Bank(
    bin: '970452',
    shortName: 'KienlongBank',
    fullName: 'Ngân hàng TMCP Kiên Long',
  ),
  Bank(
    bin: '970433',
    shortName: 'VietBank',
    fullName: 'Ngân hàng TMCP Việt Nam Thương Tín',
  ),
  Bank(bin: '970419', shortName: 'NCB', fullName: 'Ngân hàng TMCP Quốc Dân'),
  Bank(
    bin: '970430',
    shortName: 'PGBank',
    fullName: 'Ngân hàng TMCP Thịnh vượng và Phát triển',
  ),
  Bank(
    bin: '970400',
    shortName: 'Saigonbank',
    fullName: 'Ngân hàng TMCP Sài Gòn Công Thương',
  ),
  Bank(bin: '970429', shortName: 'SCB', fullName: 'Ngân hàng TMCP Sài Gòn'),
  Bank(
    bin: '970421',
    shortName: 'VRB',
    fullName: 'Ngân hàng Liên doanh Việt - Nga',
  ),
  Bank(
    bin: '970434',
    shortName: 'Indovina Bank',
    fullName: 'Ngân hàng TNHH Indovina',
  ),
  Bank(
    bin: '970424',
    shortName: 'Shinhan Bank',
    fullName: 'Ngân hàng TNHH MTV Shinhan Việt Nam',
  ),
  Bank(
    bin: '970410',
    shortName: 'Standard Chartered',
    fullName: 'Ngân hàng TNHH MTV Standard Chartered Việt Nam',
  ),
  Bank(
    bin: '970457',
    shortName: 'Woori Bank',
    fullName: 'Ngân hàng TNHH MTV Woori Việt Nam',
  ),
  Bank(
    bin: '970458',
    shortName: 'UOB',
    fullName: 'Ngân hàng TNHH MTV United Overseas Bank Việt Nam',
  ),
  Bank(
    bin: '970442',
    shortName: 'Hong Leong Bank',
    fullName: 'Ngân hàng TNHH MTV Hong Leong Việt Nam',
  ),
  Bank(
    bin: '970439',
    shortName: 'Public Bank',
    fullName: 'Ngân hàng TNHH MTV Public Việt Nam',
  ),
];

/// The bank with this [bin], or `null` when the catalogue has no such row.
///
/// Returns null rather than throwing: a BIN saved by an older build whose bank
/// was later removed must not crash the settings screen. The caller shows the
/// raw BIN and asks the user to pick again.
Bank? bankForBin(String? bin) {
  if (bin == null) return null;
  for (final bank in bankDirectory) {
    if (bank.bin == bin) return bank;
  }
  return null;
}

/// Banks matching [query], in catalogue order.
List<Bank> searchBanks(String query) =>
    bankDirectory.where((bank) => bank.matches(query)).toList();
