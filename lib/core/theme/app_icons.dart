import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// The app's icon vocabulary — Phosphor icons behind semantic names.
///
/// The ONLY place allowed to reference `PhosphorIcons*` directly, for the same
/// reason `app_colors.dart` is the only place allowed a `Color()` literal: an
/// icon picked ad-hoc at a call site is invisible to a consistency pass, and
/// the same concept ends up drawn three different ways. Call sites say what
/// they *mean* (`AppIcons.lend`), not what glyph they want.
///
/// Style rules:
/// - Default weight is **regular** — Phosphor's 1.5px stroke reads cleanly at
///   the 20–24px sizes this app uses.
/// - **Fill** variants exist only as the selected state of a nav tab, mirroring
///   the outlined/filled pairing the tabs had with Material icons.
/// - Direction icons (`lend`/`borrow`) are arrows, not phone-call glyphs: money
///   going out and up ("cho vay") vs coming in ("đi vay"). They appear next to
///   green/red amounts, so the glyph must carry the meaning on its own for
///   colour-blind readers (`BR` — direction is never colour alone).
abstract final class AppIcons {
  // ---- Navigation tabs (regular + fill pairs) ----
  static const IconData tabOverview = PhosphorIconsRegular.chartDonut;
  static const IconData tabOverviewSelected = PhosphorIconsFill.chartDonut;
  static const IconData tabLedger = PhosphorIconsRegular.notebook;
  static const IconData tabLedgerSelected = PhosphorIconsFill.notebook;
  static const IconData tabSettings = PhosphorIconsRegular.gearSix;
  static const IconData tabSettingsSelected = PhosphorIconsFill.gearSix;

  // ---- Debt direction ----
  /// Tôi cho vay — money goes out to come back: up-right.
  static const IconData lend = PhosphorIconsRegular.arrowUpRight;

  /// Tôi đi vay — money comes in: down-left.
  static const IconData borrow = PhosphorIconsRegular.arrowDownLeft;

  // ---- Statuses & feedback ----
  static const IconData success = PhosphorIconsRegular.checkCircle;
  static const IconData error = PhosphorIconsRegular.warningCircle;
  static const IconData warning = PhosphorIconsRegular.warning;
  static const IconData info = PhosphorIconsRegular.info;
  static const IconData overdue = PhosphorIconsRegular.clockCountdown;

  /// Sắp tới hạn — a calendar with content, distinct from the empty
  /// [calendar] used by the date picker field.
  static const IconData dueSoon = PhosphorIconsRegular.calendarDots;

  // ---- Actions ----
  static const IconData add = PhosphorIconsRegular.plus;
  static const IconData edit = PhosphorIconsRegular.pencilSimple;
  static const IconData delete = PhosphorIconsRegular.trash;
  static const IconData clear = PhosphorIconsRegular.x;
  static const IconData search = PhosphorIconsRegular.magnifyingGlass;
  static const IconData share = PhosphorIconsRegular.shareNetwork;
  static const IconData swap = PhosphorIconsRegular.arrowsLeftRight;

  /// Bật chế độ chọn nhiều khoản để tất toán (`BF-PAY-02`).
  ///
  /// A square, not [success]'s circle: circle-check is the *đã tất toán* status
  /// glyph, and reusing it for "bắt đầu chọn" would make one drawing mean two
  /// things on the same screen. The square echoes the checkboxes the mode turns
  /// on, so the button looks like what it does.
  static const IconData selectMultiple = PhosphorIconsRegular.checkSquare;
  static const IconData locked = PhosphorIconsRegular.lockSimple;

  // ---- Domain objects ----
  static const IconData debt = PhosphorIconsRegular.receipt;
  static const IconData payment = PhosphorIconsRegular.coins;
  static const IconData wallet = PhosphorIconsRegular.wallet;
  static const IconData bank = PhosphorIconsRegular.bank;
  static const IconData qr = PhosphorIconsRegular.qrCode;
  static const IconData calendar = PhosphorIconsRegular.calendarBlank;
  static const IconData reminder = PhosphorIconsRegular.bellRinging;
  static const IconData addContact = PhosphorIconsRegular.userPlus;
  static const IconData contactMissing = PhosphorIconsRegular.userCircleMinus;
  static const IconData addNote = PhosphorIconsRegular.notePencil;
  static const IconData exportFile = PhosphorIconsRegular.fileArrowUp;
  static const IconData importFile = PhosphorIconsRegular.fileArrowDown;

  // ---- Chrome ----
  static const IconData chevronRight = PhosphorIconsRegular.caretRight;
  static const IconData dropdown = PhosphorIconsRegular.caretDown;
  static const IconData searchEmpty = PhosphorIconsRegular.magnifyingGlassMinus;
}
