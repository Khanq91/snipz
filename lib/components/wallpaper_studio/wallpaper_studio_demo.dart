import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:snipz/core/component_demo.dart';

import 'wallpaper_studio.dart';

final wallpaperStudioDemo = ComponentDemo(
  id: 'wallpaper_studio',
  builder: (_) => const _WallpaperStudioDemo(),
  thumbnailBuilder: (_) =>
      const WallpaperStudioBackdrop(preset: WallpaperStudioPreset.violet),
);

const _wallpaperPicker = MethodChannel('snipz/wallpaper_studio');

class _WallpaperStudioDemo extends StatefulWidget {
  const _WallpaperStudioDemo();

  @override
  State<_WallpaperStudioDemo> createState() => _WallpaperStudioDemoState();
}

class _WallpaperStudioDemoState extends State<_WallpaperStudioDemo> {
  WallpaperStudioPreset _selected = WallpaperStudioPreset.violet;
  WallpaperStudioMode _mode = WallpaperStudioMode.wallpaper;
  FileImage? _imported;
  bool _busy = false;
  int _imageRevision = 0;

  bool get _canPick =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (_canPick) _restoreImage();
  }

  Future<void> _restoreImage() async {
    try {
      final path = await _wallpaperPicker.invokeMethod<String>('current');
      if (path != null && mounted && !_busy) {
        setState(() => _imported = FileImage(File(path)));
      }
    } on PlatformException {
      // The built-in wallpaper remains available.
    } on MissingPluginException {
      // The Android bridge isn't available in portable previews or tests.
    }
  }

  Future<void> _changeImage({required bool remove}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (remove) {
        await _wallpaperPicker.invokeMethod<void>('remove');
        await _imported?.evict();
        if (mounted) setState(() => _imported = null);
      } else {
        final path = await _wallpaperPicker.invokeMethod<String>('pick');
        if (path == null) return;
        final replacement = FileImage(File(path));
        await replacement.evict();
        if (mounted) {
          setState(() {
            _imported = replacement;
            _imageRevision++;
          });
        }
      }
    } on PlatformException {
      if (mounted) _reportImageError();
    } on MissingPluginException {
      if (mounted) _reportImageError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _reportImageError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Không mở hoặc lưu được ảnh nền.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: WallpaperStudio(
              key: ValueKey(_imageRevision),
              preset: _selected,
              mode: _mode,
              image: _imported,
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: WallpaperStudioPreset.values.length,
            separatorBuilder: (context, index) => const SizedBox(width: 6),
            itemBuilder: (context, index) => _StudioSwatch(
              preset: WallpaperStudioPreset.values[index],
              selected: _selected == WallpaperStudioPreset.values[index],
              onTap: () => setState(
                () => _selected = WallpaperStudioPreset.values[index],
              ),
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          children: [
            for (final (mode, label, icon) in _modes)
              ChoiceChip(
                avatar: Icon(icon, size: 16),
                label: Text(label),
                selected: _mode == mode,
                onSelected: (_) => setState(() => _mode = mode),
              ),
          ],
        ),
        if (_canPick)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _busy ? null : () => _changeImage(remove: false),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(_imported == null ? 'Nhập ảnh nền' : 'Đổi ảnh nền'),
              ),
              if (_imported != null)
                IconButton(
                  tooltip: 'Dùng lại nền preset',
                  onPressed: _busy ? null : () => _changeImage(remove: true),
                  icon: const Icon(Icons.restore),
                ),
            ],
          ),
      ],
    );
  }
}

const _modes = [
  (WallpaperStudioMode.wallpaper, 'Chỉ đổi nền', Icons.wallpaper_outlined),
  (WallpaperStudioMode.chat, 'Chat mẫu', Icons.chat_bubble_outline),
  (WallpaperStudioMode.components, 'Component mẫu', Icons.dashboard_outlined),
];

class _StudioSwatch extends StatelessWidget {
  const _StudioSwatch({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final WallpaperStudioPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 65,
            child: Column(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: selected ? colors.primary : colors.outlineVariant,
                      width: selected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        width: 55,
                        height: 36,
                        child: WallpaperStudioBackdrop(preset: preset),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  preset.label,
                  style: theme.textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
