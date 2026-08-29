import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

/// Draws the two images Play Console demands before a store listing can be
/// saved: the 512×512 store icon and the 1024×500 feature graphic.
///
/// Run with:
///
/// ```
/// flutter test tool/generate_store_assets.dart
/// ```
///
/// Lives under `tool/` for the same reason as `generate_app_icon.dart`: it
/// asserts nothing about the app, it produces build inputs. Keeping it out of
/// `test/` keeps `flutter test` honest.
///
/// ## Why these PNGs are written by hand instead of `toByteData(png)`
///
/// Flutter's PNG encoder always writes **RGBA**. Play Console chokes on a store
/// icon with an alpha channel and reports it as a vague *"một số ngôn ngữ gặp
/// lỗi"* — `so_cham_cong` lost time to exactly that and had to re-export both
/// images flattened (see `docs/play-store-assets/README.md`).
///
/// So the encoder below writes PNG **colour type 2 (truecolour, no alpha)**.
/// That makes "has no alpha channel" a property of the file format itself
/// rather than a flag someone has to remember to set — the failure cannot come
/// back. It needs no dependency: `dart:io` ships zlib, which is the only hard
/// part of PNG.
///
/// ## Why text is safe here but not in `generate_app_icon.dart`
///
/// That file avoids text entirely, because glyphs painted under `flutter test`
/// render with the test font — every character a filled em-square, so a `đ`
/// comes out a black box. This file sidesteps it by loading the **real** Be
/// Vietnam Pro faces from `assets/fonts/` through `FontLoader` before painting.
///
/// Each weight is registered as its **own family** (`_bold` / `_regular`)
/// rather than as two faces of one family. Weight matching inside a
/// synthetically loaded family is not something to rely on for an asset that
/// ships; naming the face outright removes the question.
void main() {
  // Brand tokens. Kept as literals here rather than imported from
  // `lib/core/theme/` on purpose: this is a build tool, and an image that ships
  // to a store listing should not silently change because someone retuned an
  // in-app colour. If the brand moves, move it here deliberately.
  const indigo = Color(0xFF3B4CB8);
  const indigoDeep = Color(0xFF2A357F);
  const white = Color(0xFFFFFFFF);

  const boldFamily = 'StoreAssetBold';
  const regularFamily = 'StoreAssetRegular';

  Future<void> loadFonts() async {
    Future<ByteData> read(String path) async =>
        ByteData.sublistView(await File(path).readAsBytes());

    await (FontLoader(
      boldFamily,
    )..addFont(read('assets/fonts/BeVietnamPro-Bold.ttf'))).load();
    await (FontLoader(
      regularFamily,
    )..addFont(read('assets/fonts/BeVietnamPro-Regular.ttf'))).load();
  }

  // ---- PNG (truecolour, no alpha) -----------------------------------------

  final crcTable = List<int>.generate(256, (n) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    return c;
  });

  int crc32(List<int> bytes) {
    var c = 0xFFFFFFFF;
    for (final b in bytes) {
      c = crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
    }
    return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  List<int> chunk(String type, List<int> data) {
    final typeBytes = ascii.encode(type);
    final body = <int>[...typeBytes, ...data];
    return [
      ...(ByteData(4)..setUint32(0, data.length)).buffer.asUint8List(),
      ...body,
      ...(ByteData(4)..setUint32(0, crc32(body))).buffer.asUint8List(),
    ];
  }

  /// Encodes RGBA pixels as an opaque RGB PNG, dropping the alpha channel.
  ///
  /// Throws if any pixel is not fully opaque, because dropping a partial alpha
  /// would silently change how the image looks — every canvas here paints an
  /// opaque background first, so a translucent pixel means the drawing code is
  /// wrong, not that the encoder should guess.
  Uint8List encodeOpaquePng(Uint8List rgba, int width, int height) {
    final raw = Uint8List(height * (1 + width * 3));
    var out = 0;
    for (var y = 0; y < height; y++) {
      raw[out++] = 0; // filter: None
      for (var x = 0; x < width; x++) {
        final i = (y * width + x) * 4;
        if (rgba[i + 3] != 255) {
          throw StateError(
            'Pixel ($x,$y) có alpha ${rgba[i + 3]} — canvas phải vẽ nền đục '
            'trước khi vẽ bất cứ thứ gì.',
          );
        }
        raw[out++] = rgba[i];
        raw[out++] = rgba[i + 1];
        raw[out++] = rgba[i + 2];
      }
    }

    final ihdr = ByteData(13)
      ..setUint32(0, width)
      ..setUint32(4, height)
      ..setUint8(8, 8) // bit depth
      ..setUint8(9, 2) // colour type 2 = truecolour, NO alpha
      ..setUint8(10, 0) // compression: deflate
      ..setUint8(11, 0) // filter method
      ..setUint8(12, 0); // interlace: none

    return Uint8List.fromList([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      ...chunk('IHDR', ihdr.buffer.asUint8List()),
      ...chunk('IDAT', ZLibEncoder().convert(raw)),
      ...chunk('IEND', const []),
    ]);
  }

  Future<void> writePng(
    String path,
    int width,
    int height,
    void Function(Canvas canvas) paint,
  ) async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    paint(canvas);
    final image = await recorder.endRecording().toImage(width, height);
    final rgba = await image.toByteData(format: ImageByteFormat.rawRgba);
    final bytes = encodeOpaquePng(rgba!.buffer.asUint8List(), width, height);
    await File(path).writeAsBytes(bytes);
    // ignore: avoid_print — this file's whole output is files on disk.
    print('  $path  ${width}x$height  ${bytes.length} bytes');
  }

  // ---- The mark ------------------------------------------------------------

  void arrow(
    Canvas canvas, {
    required Offset from,
    required Offset to,
    required double stroke,
    required double barb,
  }) {
    final paint = Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.drawLine(from, to, paint);

    final travel = math.atan2(to.dy - from.dy, to.dx - from.dx);
    for (final spread in [math.pi - 0.61, math.pi + 0.61]) {
      final angle = travel + spread;
      canvas.drawLine(
        to,
        to + Offset(math.cos(angle) * barb, math.sin(angle) * barb),
        paint,
      );
    }
  }

  /// The same two-arrow mark as the launcher icon, drawn in a 1024×1024 space
  /// centred on (512, 512). Callers scale and translate it into place.
  ///
  /// Duplicated from `generate_app_icon.dart` rather than shared. The two files
  /// feed different pipelines — one the launcher icon, one the store listing —
  /// and a shared helper would mean a tweak meant for one silently reshapes the
  /// other, on an asset already published to a store.
  void drawMark(Canvas canvas) {
    const cx = 512.0;
    const cy = 512.0;
    const stroke = 84.0;
    const barb = 118.0;
    const gapY = 132.0;

    arrow(
      canvas,
      from: const Offset(cx - 286, cy - gapY),
      to: const Offset(cx + 286, cy - gapY),
      stroke: stroke,
      barb: barb,
    );
    arrow(
      canvas,
      from: const Offset(cx + 210, cy + gapY),
      to: const Offset(cx - 210, cy + gapY),
      stroke: stroke,
      barb: barb,
    );
  }

  void markAt(Canvas canvas, {required Offset centre, required double box}) {
    final k = box / 1024;
    canvas.save();
    canvas.translate(centre.dx - box / 2, centre.dy - box / 2);
    canvas.scale(k);
    drawMark(canvas);
    canvas.restore();
  }

  // ---- Text ----------------------------------------------------------------

  Paragraph layout(
    String text, {
    required String family,
    required double size,
    required Color color,
    required double maxWidth,
    double letterSpacing = 0,
  }) {
    final builder =
        ParagraphBuilder(
            ParagraphStyle(
              fontFamily: family,
              fontSize: size,
              textAlign: TextAlign.left,
            ),
          )
          ..pushStyle(
            TextStyle(
              color: color,
              fontSize: size,
              fontFamily: family,
              letterSpacing: letterSpacing,
            ),
          )
          ..addText(text);
    return builder.build()..layout(ParagraphConstraints(width: maxWidth));
  }

  testWidgets('sinh ảnh store listing', (tester) async {
    // Everything below runs inside `runAsync`, and it must — same trap
    // `generate_app_icon.dart` documents.
    //
    // `testWidgets` runs its body under `FakeAsync`, where the clock only moves
    // when the test pumps it. Real I/O — reading the font files, decoding them,
    // `toImage` — never completes there, so the whole thing simply hangs until
    // the 10-minute timeout, with no error worth reading. `runAsync` steps
    // outside the fake clock. Cost of learning this twice: 10 minutes.
    await tester.runAsync(() async {
      await loadFonts();

      const dir = 'docs/play-store-assets/v1.0.0';
      await Directory(dir).create(recursive: true);

      // ---- Store icon: 512×512 ----------------------------------------------
      //
      // Full-bleed square, no rounded corners of its own — Play applies its own
      // mask and shadow, and baking in a radius would show as a rounded tile
      // inside Play's rounded tile.
      await writePng('$dir/icon-512.png', 512, 512, (canvas) {
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, 512, 512),
          Paint()..color = indigo,
        );
        markAt(canvas, centre: const Offset(256, 256), box: 512);
      });

      // ---- Feature graphic: 1024×500 ----------------------------------------
      //
      // Play crops and overlays this image on some surfaces, so everything that
      // carries meaning stays inside a generous inset — nothing important within
      // ~90px of any edge.
      await writePng('$dir/feature-graphic-1024x500.png', 1024, 500, (canvas) {
        const rect = Rect.fromLTWH(0, 0, 1024, 500);
        canvas.drawRect(
          rect,
          Paint()
            ..shader = Gradient.linear(
              const Offset(0, 0),
              const Offset(1024, 500),
              const [indigo, indigoDeep],
            ),
        );

        // A very low-contrast oversized mark bleeding off the right edge: gives
        // the panel depth without competing with the wordmark. Kept under 10%
        // opacity — at 15% it read as a second logo.
        canvas.save();
        canvas.clipRect(rect);
        canvas.saveLayer(rect, Paint()..color = const Color(0x14FFFFFF));
        markAt(canvas, centre: const Offset(905, 250), box: 620);
        canvas.restore();
        canvas.restore();

        markAt(canvas, centre: const Offset(212, 250), box: 264);

        final title = layout(
          'Sổ Ghi Nợ',
          family: boldFamily,
          size: 92,
          color: white,
          maxWidth: 640,
          letterSpacing: -1.5,
        );
        canvas.drawParagraph(title, const Offset(372, 158));

        final tagline = layout(
          'Cho vay · Đi vay · Nhắc hạn',
          family: regularFamily,
          size: 34,
          color: const Color(0xE6FFFFFF),
          maxWidth: 640,
        );
        canvas.drawParagraph(tagline, const Offset(376, 274));
      });
    });
  });
}
