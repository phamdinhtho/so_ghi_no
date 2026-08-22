import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Draws the app icon and writes the PNGs `flutter_launcher_icons` consumes.
///
/// Run with:
///
/// ```
/// flutter test tool/generate_app_icon.dart
/// dart run flutter_launcher_icons
/// ```
///
/// It lives under `tool/` and not `test/` on purpose — it asserts nothing about
/// the app, it produces build inputs. Keeping it out of `test/` keeps
/// `flutter test` honest.
///
/// ## Why the mark is pure geometry
///
/// A `đ` would be the obvious mark for a Vietnamese money app, and it is
/// deliberately **not** used: text painted inside `flutter test` renders with the
/// test font, whose every glyph is a filled em-square, so a `đ` would come out a
/// black rectangle. That is the same trap that made two money assertions in this
/// repo pass and fail for invisible reasons. Geometry sidesteps fonts entirely.
///
/// ## Why two arrows
///
/// The app's whole premise is that money goes **both ways** — most "sổ nợ" apps
/// record only what others owe you. So the mark is the same ↗ / ↙ pair the
/// direction picker already uses (`BF-DEBT-01`), which means the icon and the
/// first control the user meets share one motif.
///
/// Indigo, never green or red: those two carry meaning in this app (*phải thu* /
/// *phải trả*) and spending them on identity is what makes them stop reading as
/// data. See `.claude/skills/so-ghi-no-design/SKILL.md`.
void main() {
  const size = 1024.0;

  // `primary` from tokens.md. The icon is the one place the brand colour appears
  // with nothing else competing, so it is the unmodified token.
  const indigo = Color(0xFF3B4CB8);
  const white = Color(0xFFFFFFFF);

  /// Draws one arrow: a round-capped shaft plus two round-capped barbs.
  ///
  /// Barbs rather than a filled triangle so the whole mark reads as drawn with
  /// one pen — a filled head at one end of a stroked shaft looks like two
  /// different weights at small sizes.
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

    // Barbs at ±35° off the reversed travel direction — wide enough to stay
    // legible at 48px, tight enough not to fuse with the shaft the way ±38°
    // did on the first attempt.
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

  /// The two-arrow mark, centred, scaled by [scale] of the canvas.
  ///
  /// [scale] exists for the adaptive-icon foreground: Android may crop and mask
  /// that layer to any shape, so the mark has to sit inside the inner ~66%.
  ///
  /// ## Horizontal and clearly separated, after a failed first attempt
  ///
  /// The first version put both arrows on the same 45° axis, close together, to
  /// mirror the picker's ↗ / ↙. Rendered, it was unusable: at a stroke of 78 and
  /// a gap of 62 the shafts touched, the barbs collided, and the whole thing read
  /// as one zigzag — the standard "resize diagonally" glyph, not two directions.
  /// Two arrows on one diagonal axis will always collapse into that.
  ///
  /// So: horizontal, stacked, generously separated, and **unequal in length**.
  /// The unequal lengths do real work — they say the two sides of the book are
  /// different amounts, which is the netting idea the whole app is built on, and
  /// they stop the mark reading as a symmetrical "sync" arrow pair.
  void drawMark(Canvas canvas, {required double scale}) {
    const cx = size / 2;
    const cy = size / 2;

    final stroke = 84.0 * scale;
    final barb = 118.0 * scale;
    final gapY = 132.0 * scale;

    // Top: longer, pointing right — "phải thu", the side people open the app for.
    final topHalf = 286.0 * scale;
    arrow(
      canvas,
      from: Offset(cx - topHalf, cy - gapY),
      to: Offset(cx + topHalf, cy - gapY),
      stroke: stroke,
      barb: barb,
    );

    // Bottom: shorter, pointing left — "phải trả".
    final bottomHalf = 210.0 * scale;
    arrow(
      canvas,
      from: Offset(cx + bottomHalf, cy + gapY),
      to: Offset(cx - bottomHalf, cy + gapY),
      stroke: stroke,
      barb: barb,
    );
  }

  Future<void> writePng(
    String path,
    void Function(Canvas canvas) paint, {
    double side = size,
  }) async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    paint(canvas);
    final image = await recorder.endRecording().toImage(
      side.round(),
      side.round(),
    );
    final bytes = await image.toByteData(format: ImageByteFormat.png);
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    // ignore: avoid_print
    print('wrote $path (${side.round()}px)');
  }

  testWidgets('generate app icon PNGs', (tester) async {
    // Everything here runs inside `runAsync`, and it must.
    //
    // `testWidgets` executes its body under `FakeAsync`, where the clock only
    // advances when the test framework says so. `Picture.toImage` and
    // `Image.toByteData` are real calls down into the engine, so their futures
    // never complete against a fake clock — the first `await` simply hangs
    // forever, with no error and no timeout worth reading. `runAsync` steps
    // outside the fake clock for exactly this reason.
    await tester.runAsync(() async {
      // Full icon: indigo field, rounded like a launcher tile so the standalone
      // PNG looks right anywhere it is shown unmasked.
      await writePng('assets/branding/icon.png', (canvas) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, size, size),
            const Radius.circular(size * 0.22),
          ),
          Paint()..color = indigo,
        );
        drawMark(canvas, scale: 1);
      });

      // Adaptive foreground: transparent, mark near full-bleed.
      //
      // NOT shrunk to 62% as the first version did, and the arithmetic is the
      // reason. `flutter_launcher_icons` writes this image into the adaptive
      // XML already wrapped in `android:inset="16%"`, which maps it onto the
      // 72dp safe zone of the 108dp canvas. So this image *is* the safe zone —
      // shrinking inside it too shrank twice, leaving the mark at 0.62 × 0.68 ≈
      // 42% of the tile, which reads as a small logo floating in a big square.
      await writePng('assets/branding/icon_foreground.png', (canvas) {
        drawMark(canvas, scale: 0.95);
      });

      // Simulates what the launcher actually composites: a circular mask (the
      // harshest common shape) over the flat background colour, with the
      // foreground inset the same 16% the adaptive XML applies. Worth rendering
      // because the standalone PNG cannot show whether the mark survives the
      // mask.
      await writePng('assets/branding/preview_adaptive.png', (canvas) {
        canvas.drawCircle(
          const Offset(size / 2, size / 2),
          size / 2,
          Paint()..color = indigo,
        );
        drawMark(canvas, scale: 0.95 * 0.68);
      });

      // Small previews, purely so the mark can be judged at the size it is
      // actually seen. An icon that only works at 1024 is not an icon.
      for (final side in [48.0, 96.0, 192.0]) {
        await writePng('assets/branding/preview_${side.round()}.png', (canvas) {
          final k = side / size;
          canvas.scale(k);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(0, 0, size, size),
              const Radius.circular(size * 0.22),
            ),
            Paint()..color = indigo,
          );
          drawMark(canvas, scale: 1);
        }, side: side);
      }
    });
  });
}
