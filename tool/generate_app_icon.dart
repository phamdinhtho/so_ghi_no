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
/// The `$` is drawn out of strokes, not text. Text painted inside
/// `flutter test` renders with the test font, whose every glyph is a filled
/// em-square, so a real `$` would come out a black rectangle. That is the same
/// trap that made two money assertions in this repo pass and fail for invisible
/// reasons. Geometry sidesteps fonts entirely.
///
/// ## Why a book, a $ and a pen
///
/// The app is a *sổ* — a ledger you write in. The book says "record", the `$`
/// says "money", the pen says "you are the one writing it down". It replaces the
/// earlier two-arrow mark (↗ / ↙, the same pair as the direction picker), which
/// said "money goes both ways" but not what the app *is*.
///
/// Why `$` and not `₫`, which the first cut drew: owner's call, 2026-09-21. A
/// `₫` is a `d` with two extra bars — at 48px it reads as a plain "d" unless
/// you already know the sign, whereas `$` reads as "money" on sight. The launcher
/// icon does not need to name a currency; the app's own screens do that.
///
/// ## Why green, when the app's own primary is indigo
///
/// Inside the app, green and red carry meaning (*phải thu* / *phải trả*), which
/// is why the in-app brand primary is indigo — see
/// `.claude/skills/so-ghi-no-design/SKILL.md`. The launcher icon lives on the
/// home screen, outside the UI, where nothing is a debt amount, so that argument
/// does not reach it. Owner's call, 2026-09-21: the icon takes `so_cham_cong`'s
/// field colour **exactly** (`#17A566`, plus its deep green and mint tint) so
/// the two apps read as one family on the launcher; the glyph tells them apart.
void main() {
  const size = 1024.0;

  // `so_cham_cong`'s launcher palette, copied rather than approximated — a
  // "close enough" green is what makes two apps look related-but-not-quite.
  const green = Color(0xFF17A566);
  const deepGreen = Color(0xFF0B5637);
  const mint = Color(0xFFD3F3E1);
  const white = Color(0xFFFFFFFF);

  /// The `$` sign: an S with a short stem poking out above and below.
  ///
  /// One round-capped pen throughout, like the rest of the mark. [origin] is the
  /// glyph's centre. The S is two stacked ovals — the upper swept
  /// counter-clockwise, the lower clockwise — joined where both run horizontally
  /// through the centre, so the curve is continuous.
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

  /// A pen with its nib at [tip], leaning by [angle] radians (clockwise), so the
  /// tail points up and to the right.
  ///
  /// It is outlined in [green] — the field colour — before it is drawn. Where the
  /// pen crosses the white cover that outline cuts it cleanly away from the page;
  /// where it sits on the green field the outline is invisible. Without it the
  /// deep-green barrel merges into the spine and the nib into the page.
  void pen(Canvas canvas, {required Offset tip, required double angle}) {
    const half = 38.0; // half barrel width
    const cone = 100.0; // nib cone length
    const barrel = 300.0;
    const point = 27.0; // where the deep-green point ends and the cone begins
    // The cone's edge slope, so the point continues the cone's line exactly.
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
    // A white ring near the tail — the one detail that says "pen" rather than
    // "stick" once the nib is small.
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

  /// The book-and-pen mark, centred, scaled by [scale] of the canvas.
  ///
  /// [scale] exists for the adaptive-icon foreground: Android may crop and mask
  /// that layer to any shape, so the mark has to sit inside the inner ~66%.
  ///
  /// Authored in a 1024 space around its own bounding box's centre, so scaling
  /// keeps it centred.
  void drawMark(Canvas canvas, {required double scale}) {
    canvas.save();
    canvas.translate(size / 2, size / 2);
    // 1.12 is the mark's own size against the tile: it fills ~62% of the full
    // icon, in line with `so_cham_cong` (~54–60%) and the two-arrow mark it
    // replaces (~64%). Kept separate from [scale] so the adaptive foreground can
    // still shrink or grow the whole thing without touching the proportions.
    canvas.scale(scale * 1.12);
    // The book is heavier on the left and the pen sticks out on the right, so the
    // bounding box's centre is not the origin; this puts it back.
    canvas.translate(13, 9);

    // Cover: square on the spine side, rounder on the open side.
    const cover = Rect.fromLTRB(-300, -290, 140, 250);
    final coverShape = RRect.fromRectAndCorners(
      cover,
      topLeft: const Radius.circular(24),
      bottomLeft: const Radius.circular(24),
      topRight: const Radius.circular(48),
      bottomRight: const Radius.circular(48),
    );

    // Page block peeking out under the cover at the bottom and open edge.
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

    // Spine, clipped to the cover so it inherits the cover's corners.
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
      // Full icon: green field, rounded like a launcher tile so the standalone
      // PNG looks right anywhere it is shown unmasked.
      await writePng('assets/branding/icon.png', (canvas) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, size, size),
            const Radius.circular(size * 0.22),
          ),
          Paint()..color = green,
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
          Paint()..color = green,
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
            Paint()..color = green,
          );
          drawMark(canvas, scale: 1);
        }, side: side);
      }
    });
  });
}
