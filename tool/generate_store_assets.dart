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
  // Icon palette — `so_cham_cong`'s launcher colours, matching
  // `generate_app_icon.dart`, NOT the in-app tokens (whose primary is indigo).
  // Kept as literals here rather than imported from `lib/core/theme/` on
  // purpose: this is a build tool, and an image that ships to a store listing
  // should not silently change because someone retuned an in-app colour. If the
  // brand moves, move it here deliberately.
  const green = Color(0xFF17A566);
  const greenDeep = Color(0xFF0E7C4D);
  const deepGreen = Color(0xFF0B5637);
  const mint = Color(0xFFD3F3E1);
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

  /// The `$` sign, out of strokes — see `generate_app_icon.dart` for why it is
  /// not text, and why `$` rather than `₫`.
  void dollar(Canvas canvas, {required Offset origin, required Color color}) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 36
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    const rx = 64.0;
    const ry = 54.0;
    // Where the S's two ends stop, as an angle off the horizontal. Bigger opens
    // the S up; smaller curls the ends in until they touch the bowls.
    const tail = 0.61;
    const sweep = 3 * math.pi / 2 - tail;

    final upper = Rect.fromCenter(
      center: origin + const Offset(0, -ry),
      width: rx * 2,
      height: ry * 2,
    );
    final lower = Rect.fromCenter(
      center: origin + const Offset(0, ry),
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawPath(
      Path()
        ..arcTo(upper, -tail, -sweep, true)
        ..arcTo(lower, -math.pi / 2, sweep, false),
      paint,
    );

    // Two short stubs, not a line through the S: a bar across the middle splits
    // both bowls in half and at 48px turns the S into a hatched blob.
    const stem = 146.0;
    for (final sign in [-1.0, 1.0]) {
      canvas.drawLine(
        origin + Offset(0, sign * stem),
        origin + Offset(0, sign * 2 * ry),
        paint,
      );
    }
  }

  /// A pen with its nib at [tip], leaning [angle] radians clockwise, outlined in
  /// the field colour so it cuts cleanly away from the white cover.
  void pen(Canvas canvas, {required Offset tip, required double angle}) {
    const half = 38.0;
    const cone = 100.0;
    const barrel = 300.0;
    const point = 27.0;
    const pointHalf = half * point / cone;

    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(angle);

    final barrelRect = RRect.fromLTRBAndCorners(
      -half,
      -cone - barrel,
      half,
      -cone + 1,
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
    );
    final silhouette = Path()
      ..addPolygon(const [
        Offset(0, 0),
        Offset(-half, -cone),
        Offset(half, -cone),
      ], true)
      ..addRRect(barrelRect);

    canvas.drawPath(
      silhouette,
      Paint()
        ..color = green
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      silhouette,
      Paint()
        ..color = green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 34
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    canvas.drawRRect(
      barrelRect,
      Paint()
        ..color = deepGreen
        ..isAntiAlias = true,
    );
    canvas.drawRect(
      const Rect.fromLTRB(
        -half,
        -cone - barrel + 48,
        half,
        -cone - barrel + 74,
      ),
      Paint()..color = white,
    );
    canvas.drawPath(
      Path()..addPolygon(const [
        Offset(-pointHalf, -point),
        Offset(pointHalf, -point),
        Offset(half, -cone),
        Offset(-half, -cone),
      ], true),
      Paint()
        ..color = mint
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      Path()..addPolygon(const [
        Offset(0, 0),
        Offset(-pointHalf, -point),
        Offset(pointHalf, -point),
      ], true),
      Paint()
        ..color = deepGreen
        ..isAntiAlias = true,
    );

    canvas.restore();
  }

  /// The same book-and-pen mark as the launcher icon, drawn in a 1024×1024 space
  /// centred on (512, 512). Callers scale and translate it into place.
  ///
  /// Duplicated from `generate_app_icon.dart` rather than shared. The two files
  /// feed different pipelines — one the launcher icon, one the store listing —
  /// and a shared helper would mean a tweak meant for one silently reshapes the
  /// other, on an asset already published to a store.
  void drawMark(Canvas canvas) {
    canvas.save();
    canvas.translate(512, 512);
    canvas.scale(1.12);
    canvas.translate(13, 9);

    const cover = Rect.fromLTRB(-300, -290, 140, 250);
    final coverShape = RRect.fromRectAndCorners(
      cover,
      topLeft: const Radius.circular(24),
      bottomLeft: const Radius.circular(24),
      topRight: const Radius.circular(48),
      bottomRight: const Radius.circular(48),
    );

    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        cover.left + 20,
        cover.top + 20,
        cover.right + 20,
        cover.bottom + 22,
        topRight: const Radius.circular(48),
        bottomRight: const Radius.circular(48),
        bottomLeft: const Radius.circular(24),
      ),
      Paint()
        ..color = mint
        ..isAntiAlias = true,
    );
    canvas.drawRRect(
      coverShape,
      Paint()
        ..color = white
        ..isAntiAlias = true,
    );

    canvas.save();
    canvas.clipRRect(coverShape);
    canvas.drawRect(
      Rect.fromLTRB(cover.left, cover.top, cover.left + 58, cover.bottom),
      Paint()..color = deepGreen,
    );
    canvas.restore();

    dollar(canvas, origin: const Offset(-72, -22), color: green);
    pen(canvas, tip: const Offset(20, 216), angle: 0.61);

    canvas.restore();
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
          Paint()..color = green,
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
              const [green, greenDeep],
            ),
        );

        // A very low-contrast oversized mark bleeding off the right edge: gives
        // the panel depth without competing with the wordmark. Kept under 10%
        // opacity — at 15% it read as a second logo.
        canvas.save();
        canvas.clipRect(rect);
        canvas.saveLayer(rect, Paint()..color = const Color(0x0FFFFFFF));
        markAt(canvas, centre: const Offset(960, 250), box: 600);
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
