import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Three ways to view the same wallpaper and palette.
enum WallpaperStudioMode { wallpaper, chat, components }

/// Original palettes and motifs for a Wallpaper Studio preview.
///
/// The two colors in each brightness pair are the first and last color
/// stops. The preset's accent also seeds the sample Material color scheme.
enum WallpaperStudioPreset {
  violet(
    'Tím Xanh',
    Color(0xFFDDD7FA),
    Color(0xFF879ADB),
    Color(0xFF232047),
    Color(0xFF24396B),
    Color(0xFF7458CF),
  ),
  moss(
    'Rêu',
    Color(0xFFE0E9C4),
    Color(0xFF86AA87),
    Color(0xFF243525),
    Color(0xFF354A30),
    Color(0xFF4E8058),
  ),
  ice(
    'Băng',
    Color(0xFFDBF0F6),
    Color(0xFF8BC1D5),
    Color(0xFF142F41),
    Color(0xFF235365),
    Color(0xFF287E9E),
  ),
  midnight(
    'Lam Đêm',
    Color(0xFFCCDDF8),
    Color(0xFF8696D5),
    Color(0xFF141D3C),
    Color(0xFF304878),
    Color(0xFF415CB5),
  ),
  jade(
    'Đá Ngọc',
    Color(0xFFE2F0D5),
    Color(0xFF8CC8B5),
    Color(0xFF12382F),
    Color(0xFF245346),
    Color(0xFF287F66),
  ),
  coral(
    'San Hô',
    Color(0xFFFFE2CF),
    Color(0xFFF39E99),
    Color(0xFF47282E),
    Color(0xFF734039),
    Color(0xFFC45345),
  ),
  orchid(
    'Hồng Tím',
    Color(0xFFF7D9EC),
    Color(0xFFC794D6),
    Color(0xFF372540),
    Color(0xFF603761),
    Color(0xFF9C4F9E),
  ),
  amber(
    'Hổ Phách',
    Color(0xFFF8EAC4),
    Color(0xFFD3AB6F),
    Color(0xFF382B24),
    Color(0xFF64422B),
    Color(0xFF9B692D),
  );

  const WallpaperStudioPreset(
    this.label,
    this.lightStart,
    this.lightEnd,
    this.darkStart,
    this.darkEnd,
    this.accent,
  );

  final String label;
  final Color lightStart;
  final Color lightEnd;
  final Color darkStart;
  final Color darkEnd;
  final Color accent;
}

/// Original Flutter wallpaper, chat, and component previews.
///
/// Give this widget finite bounds. Provide an [image] from the host app to
/// replace the generated wallpaper while keeping the chosen accent.
class WallpaperStudio extends StatelessWidget {
  const WallpaperStudio({
    super.key,
    this.preset = WallpaperStudioPreset.violet,
    this.mode = WallpaperStudioMode.wallpaper,
    this.brightness,
    this.image,
  });

  final WallpaperStudioPreset preset;
  final WallpaperStudioMode mode;
  final Brightness? brightness;
  final ImageProvider<Object>? image;

  @override
  Widget build(BuildContext context) {
    final effectiveBrightness = brightness ?? Theme.of(context).brightness;
    final scheme = ColorScheme.fromSeed(
      seedColor: preset.accent,
      brightness: effectiveBrightness,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        WallpaperStudioBackdrop(
          preset: preset,
          brightness: effectiveBrightness,
        ),
        if (image case final wallpaper?)
          Image(
            image: wallpaper,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox.shrink(),
          ),
        if (mode != WallpaperStudioMode.wallpaper)
          Theme(
            data: Theme.of(context).copyWith(colorScheme: scheme),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(14),
                  children: [
                    if (mode == WallpaperStudioMode.chat)
                      const _StudioConversation()
                    else
                      const _StudioComponents(),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The preset wallpaper by itself. Useful for swatches or as a backdrop
/// behind another widget.
class WallpaperStudioBackdrop extends StatelessWidget {
  const WallpaperStudioBackdrop({
    super.key,
    required this.preset,
    this.brightness,
    this.child,
  });

  final WallpaperStudioPreset preset;
  final Brightness? brightness;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _StudioWallpaperPainter(
      preset,
      brightness ?? Theme.of(context).brightness,
    ),
    child: child ?? const SizedBox.expand(),
  );
}

class _StudioWallpaperPainter extends CustomPainter {
  const _StudioWallpaperPainter(this.preset, this.brightness);

  final WallpaperStudioPreset preset;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final dark = brightness == Brightness.dark;
    final start = dark ? preset.darkStart : preset.lightStart;
    final end = dark ? preset.darkEnd : preset.lightEnd;
    final bounds = Offset.zero & size;

    final background = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: const [0, .55, 1],
      colors: [start, Color.lerp(start, end, .42)!, end],
    );
    canvas.drawRect(bounds, Paint()..shader = background.createShader(bounds));
    final gloss = RadialGradient(
      center: const Alignment(.83, -.65),
      radius: 1.05,
      colors: [
        preset.accent.withValues(alpha: dark ? .24 : .18),
        preset.accent.withValues(alpha: 0),
      ],
    );
    canvas.drawRect(bounds, Paint()..shader = gloss.createShader(bounds));

    final step = (size.shortestSide / 4.4).clamp(18.0, 68.0);
    final unit = step * .27;
    final mark = Paint()
      ..color = Color.lerp(
        start,
        dark ? Colors.white : preset.accent,
        dark ? .56 : .87,
      )!.withValues(alpha: dark ? .22 : .29)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.clipRect(bounds);
    for (var row = 0; row * step < size.height + step; row++) {
      for (var column = -1; column * step < size.width + step; column++) {
        final n = (row * 19 + column * 7 + preset.index * 11) % 13;
        canvas.save();
        canvas.translate(
          (column + .38 + (row.isOdd ? .43 : 0)) * step,
          (row + .38 + (n - 6) * .035) * step,
        );
        canvas.rotate((n - 6) * .058);
        canvas.scale(unit);
        _paintMark(canvas, mark);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  void _paintMark(Canvas canvas, Paint paint) {
    switch (preset) {
      case WallpaperStudioPreset.violet:
        canvas.drawOval(const Rect.fromLTRB(-1.15, -.50, 1.15, .50), paint);
        canvas.drawCircle(Offset.zero, .29, paint);
        canvas.drawCircle(const Offset(.76, -.33), .11, paint);
      case WallpaperStudioPreset.moss:
        final fern = Path()
          ..moveTo(-.69, .79)
          ..quadraticBezierTo(-.05, .16, .56, -.75);
        for (var i = 0; i < 4; i++) {
          final x = -.49 + .27 * i;
          final y = .54 - .33 * i;
          fern
            ..moveTo(x, y)
            ..quadraticBezierTo(x - .39, y - .09, x - .36, y - .49)
            ..moveTo(x, y)
            ..quadraticBezierTo(x + .38, y + .02, x + .49, y - .26);
        }
        canvas.drawPath(fern, paint);
      case WallpaperStudioPreset.ice:
        for (var i = 0; i < 6; i++) {
          canvas.save();
          canvas.rotate(i * math.pi / 3);
          final shard = Path()
            ..moveTo(0, 0)
            ..lineTo(0, -.86)
            ..moveTo(-.25, -.62)
            ..lineTo(0, -.41)
            ..lineTo(.25, -.62);
          canvas.drawPath(shard, paint);
          canvas.restore();
        }
      case WallpaperStudioPreset.midnight:
        final current = Path();
        for (var i = 0; i < 3; i++) {
          final y = -.46 + i * .40;
          current
            ..moveTo(-1, y + .16)
            ..cubicTo(-.37, y - .55, .33, y + .56, 1, y - .17);
        }
        canvas.drawPath(current, paint);
      case WallpaperStudioPreset.jade:
        final facet = Path()
          ..moveTo(-.64, -.12)
          ..lineTo(-.31, -.65)
          ..lineTo(.45, -.58)
          ..lineTo(.76, -.03)
          ..lineTo(.04, .72)
          ..close()
          ..moveTo(-.64, -.12)
          ..lineTo(.76, -.03)
          ..moveTo(-.31, -.65)
          ..lineTo(.04, .72)
          ..lineTo(.45, -.58);
        canvas.drawPath(facet, paint);
      case WallpaperStudioPreset.coral:
        for (var i = 0; i < 5; i++) {
          final center = Offset((i - 2) * .39, -.24 + (i - 2).abs() * .28);
          canvas.drawCircle(center, .20, paint);
          canvas.drawLine(
            const Offset(0, .8),
            center + const Offset(0, .20),
            paint,
          );
        }
      case WallpaperStudioPreset.orchid:
        for (var i = 0; i < 4; i++) {
          canvas.save();
          canvas.rotate(i * math.pi / 2 + math.pi / 4);
          canvas.drawOval(const Rect.fromLTRB(-.24, -.86, .24, -.13), paint);
          canvas.restore();
        }
        canvas.drawCircle(Offset.zero, .13, paint);
      case WallpaperStudioPreset.amber:
        final rays = Path()
          ..moveTo(0, -.90)
          ..quadraticBezierTo(.13, -.13, .86, 0)
          ..quadraticBezierTo(.13, .13, 0, .90)
          ..quadraticBezierTo(-.13, .13, -.86, 0)
          ..quadraticBezierTo(-.13, -.13, 0, -.90)
          ..close();
        canvas.drawPath(rays, paint);
        canvas.drawCircle(const Offset(.73, -.72), .10, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StudioWallpaperPainter oldDelegate) =>
      preset != oldDelegate.preset || brightness != oldDelegate.brightness;
}

class _StudioConversation extends StatelessWidget {
  const _StudioConversation();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.center,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                'Trao đổi ý tưởng',
                style: TextStyle(color: colors.onSurface),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const _StudioBubble('Mình gửi bản phác thảo mới nhé.'),
        const SizedBox(height: 8),
        const _StudioBubble('Được! Mình thích bảng màu này.', outgoing: true),
        const SizedBox(height: 8),
        const _StudioBubble('Thử thêm một nền nhạt hơn xem sao.'),
      ],
    );
  }
}

class _StudioBubble extends StatelessWidget {
  const _StudioBubble(this.text, {this.outgoing = false});

  final String text;
  final bool outgoing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: outgoing ? colors.primaryContainer : colors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(outgoing ? 18 : 5),
              bottomRight: Radius.circular(outgoing ? 5 : 18),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              text,
              style: TextStyle(
                color: outgoing ? colors.onPrimaryContainer : colors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudioComponents extends StatefulWidget {
  const _StudioComponents();

  @override
  State<_StudioComponents> createState() => _StudioComponentsState();
}

class _StudioComponentsState extends State<_StudioComponents> {
  bool _saved = false;
  bool _pinned = false;
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: colors.surface,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _section == 0
                      ? Icons.palette_outlined
                      : Icons.collections_bookmark_outlined,
                  color: colors.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  _section == 0 ? 'Bảng ý tưởng' : 'Bộ sưu tập',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: colors.onSurface),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton(
                      onPressed: () => setState(() => _saved = !_saved),
                      child: Text(_saved ? 'Đã lưu' : 'Lưu mẫu'),
                    ),
                    FilterChip(
                      label: const Text('Đánh dấu'),
                      selected: _pinned,
                      onSelected: (value) => setState(() => _pinned = value),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: colors.surface,
              indicatorColor: colors.secondaryContainer,
            ),
            child: NavigationBar(
              height: 64,
              selectedIndex: _section,
              onDestinationSelected: (value) =>
                  setState(() => _section = value),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  label: 'Mẫu',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmark_border),
                  label: 'Đã lưu',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
