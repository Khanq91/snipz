import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '_dock.dart';

/// The premium surface and optical settings used by Muzicz.
Widget buildMuziczLiquidGlassDock(
  BuildContext context,
  double height,
  MuziczDockPalette palette,
  Widget child,
) => GlassCard(
  key: const ValueKey('muzicz-liquid-glass-dock'),
  height: height,
  padding: EdgeInsets.zero,
  useOwnLayer: true,
  quality: GlassQuality.premium,
  shape: const LiquidRoundedSuperellipse(borderRadius: 30),
  clipBehavior: Clip.antiAlias,
  settings: LiquidGlassSettings(
    glassColor: palette.isDark
        ? palette.glassTint.withValues(alpha: .04)
        : palette.surface.withValues(alpha: .78),
    thickness: 34,
    blur: 2,
    lightIntensity: palette.isDark ? .52 : .25,
    chromaticAberration: .025,
    ambientStrength: .14,
    ambientRim: .16,
    refractiveIndex: 1.28,
    saturation: 1.4,
    glowIntensity: palette.isDark ? .9 : .2,
  ),
  child: child,
);
