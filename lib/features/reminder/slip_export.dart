/// Turns the on-screen reminder slip into a file and hands it to another app.
///
/// This is the **only** place in the project where data deliberately leaves the
/// device, and it is the narrow exception `BR-27` was written for: one slip, one
/// debt, one contact, and only when the user taps share.
///
/// ## Why the PDF is a picture
///
/// The PDF contains a single raster image and **no text objects at all**. That is
/// deliberate, and it sidesteps the trap the neighbouring `so_cham_cong` repo
/// documented from the other side: the `pdf` package's built-in fonts carry no
/// Vietnamese diacritics, so any `pw.Text('Còn phải trả')` renders as blanks or
/// tofu unless a TTF is bundled and embedded. That repo could skip the font
/// because its document had no words in it. This one is nothing *but* words.
///
/// Embedding a Vietnamese font would work, and cost a megabyte or two of asset
/// plus a second layout engine to keep looking like the app. Rendering the exact
/// Flutter widget once and dropping the bitmap into a page keeps a single source
/// of truth for the design and cannot disagree with the PNG people actually see.
/// The trade is resolution, which for a one-page slip nobody zooms into is not a
/// trade at all.
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../utils/ascii_fold.dart';

/// How the share attempt ended, in the terms the UI has to speak.
enum SlipShareOutcome {
  /// Handed to another app. Whether the user then *sent* it is not knowable and
  /// not this app's business.
  shared,

  /// The user backed out of the system share sheet. `EC-11` — a valid choice,
  /// so this must not surface as an error.
  cancelled,

  /// Nothing on the device would take it. `EC-10` — the file still exists, so
  /// the UI reports where rather than reporting a failure the user cannot act
  /// on.
  noTarget,
}

/// Result of a share, carrying the path so `EC-10` can name it.
typedef SlipShareResult = ({SlipShareOutcome outcome, String path});

/// Pixel density the slip is captured at.
///
/// 3× turns the card's fixed 360 logical points into a 1 080 px wide image:
/// sharp on any phone, printable at small sizes, and a file size that sends over
/// mobile data without anyone waiting.
const double slipPixelRatio = 3;

/// The file format the user picked.
enum SlipFormat {
  /// Default. Chat apps preview an image inline, so the recipient reads the slip
  /// without deciding whether to open an attachment from someone asking for
  /// money.
  png,

  /// `AF-03`. Prints cleanly and looks like a document, at the cost of being a
  /// file someone has to tap.
  pdf,
}

/// Captures the widget behind [boundaryKey] and shares it as [format].
///
/// [debtorName] only names the file — it is folded to ASCII because a filename
/// with diacritics survives Android, then arrives mangled through some chat
/// apps, and a slip called "Ph?m ??nh Th?.png" reads as a broken app.
Future<SlipShareResult> shareSlip({
  required GlobalKey boundaryKey,
  required SlipFormat format,
  required String debtorName,
  required int debtId,
  required String shareText,
}) async {
  final png = await capturePng(boundaryKey);
  final slug = _fileSlug(debtorName, debtId);

  final directory = await getTemporaryDirectory();
  final bytes = format == SlipFormat.pdf ? await _wrapInPdf(png) : png;
  final extension = format == SlipFormat.pdf ? 'pdf' : 'png';
  final path = p.join(directory.path, 'nhac-no-$slug.$extension');

  final file = await File(path).writeAsBytes(bytes, flush: true);

  final result = await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path)],
      // Text alongside the file so a plain-text channel still carries the ask.
      // Deliberately short: the slip says everything, and a long message turns
      // a document into a lecture.
      text: shareText,
      subject: 'Nhắc nợ',
    ),
  );

  return (outcome: _outcomeOf(result.status), path: file.path);
}

/// Renders the widget behind [boundaryKey] to PNG bytes.
///
/// Separate from sharing so it can be tested, and so a future "save without
/// sharing" needs no new capture path.
Future<Uint8List> capturePng(GlobalKey boundaryKey) async {
  final object = boundaryKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) {
    // Reaching here means the key was not attached to a `RepaintBoundary` that
    // has been laid out — a wiring mistake, not a runtime condition, so it
    // should be loud rather than silently producing an empty slip.
    throw StateError('slip boundary is not mounted');
  }

  final image = await object.toImage(pixelRatio: slipPixelRatio);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('slip could not be encoded as PNG');
    return data.buffer.asUint8List();
  } finally {
    // `ui.Image` holds native memory that GC does not reclaim promptly. A slip
    // is ~1080×1400 at 4 bytes a pixel, so leaking one per share adds up on a
    // screen the user may re-share from repeatedly.
    image.dispose();
  }
}

/// Wraps [png] as the single full-bleed page of a PDF.
Future<Uint8List> _wrapInPdf(Uint8List png) async {
  final document = pw.Document();
  final image = pw.MemoryImage(png);

  document.addPage(
    pw.Page(
      // Page sized to the image rather than A4, so there is no letterboxing and
      // no decision about where on a sheet the slip sits. Printing scales it to
      // whatever paper is loaded.
      pageFormat: PdfPageFormat(
        image.width!.toDouble(),
        image.height!.toDouble(),
      ),
      build: (context) => pw.Image(image),
    ),
  );

  return Uint8List.fromList(await document.save());
}

SlipShareOutcome _outcomeOf(ShareResultStatus status) => switch (status) {
  ShareResultStatus.success => SlipShareOutcome.shared,
  ShareResultStatus.dismissed => SlipShareOutcome.cancelled,
  // Android reports `unavailable` when it cannot tell what happened as well as
  // when nothing could handle the intent. Treating it as "the file is on disk,
  // here is where" is right for both: it never claims a send that may not have
  // happened, and it never hides a file the user could still use.
  ShareResultStatus.unavailable => SlipShareOutcome.noTarget,
};

/// A filename-safe stem. The debt id is appended so two contacts with the same
/// name (`BR-06` allows that) do not overwrite each other's slip in temp.
String _fileSlug(String debtorName, int debtId) {
  final folded = asciiFold(debtorName).toLowerCase().replaceAll(' ', '-');
  return folded.isEmpty ? '$debtId' : '$folded-$debtId';
}
