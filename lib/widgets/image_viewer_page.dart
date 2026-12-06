import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ImageViewerDialog extends StatefulWidget {
  final List<File> files;
  final List<String> titles;
  final int initialIndex;
  final Future<void> Function(int index)? onCopy;
  final Future<void> Function(int index)? onSave;

  const ImageViewerDialog({
    super.key,
    required this.files,
    required this.titles,
    this.initialIndex = 0,
    this.onCopy,
    this.onSave,
  });

  @override
  State<ImageViewerDialog> createState() => _ImageViewerDialogState();
}

class _ImageViewerDialogState extends State<ImageViewerDialog> {
  late final PageController _pageCtrl;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.files.length - 1);
    _pageCtrl = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.files.length) return;
    _pageCtrl.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.files.length;
    final title = _currentIndex < widget.titles.length
        ? widget.titles[_currentIndex]
        : '图片预览';

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      backgroundColor: const Color(0xFF14161A),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Focus(
        autofocus: true,
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent) {
            if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
              _goTo(_currentIndex - 1);
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
              _goTo(_currentIndex + 1);
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.escape) {
              Navigator.of(context).pop();
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: Stack(
            children: [
              // Main zoomable & swipeable image area (right-click to copy on Windows, long-press to save on Android)
              Positioned.fill(
                top: 48,
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: total,
                  onPageChanged: (i) => setState(() => _currentIndex = i),
                  itemBuilder: (_, idx) {
                    final file = widget.files[idx];
                    return GestureDetector(
                      onSecondaryTap: Platform.isWindows && widget.onCopy != null
                          ? () => widget.onCopy!(idx)
                          : null,
                      onLongPress: !Platform.isWindows && widget.onSave != null
                          ? () => widget.onSave!(idx)
                          : null,
                      child: Center(
                        child: InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 5.0,
                          child: Image.file(
                            file,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Text(
                              '无法加载图片',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Top bar: Title on left, Close button (×) on top-right
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 48,
                child: Container(
                  padding: const EdgeInsets.only(left: 16, right: 8),
                  color: Colors.black38,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          total > 1
                              ? '(${_currentIndex + 1}/$total) $title'
                              : title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (Platform.isWindows)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Text(
                            '右键图片可直接复制',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: '关闭 (Esc)',
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),

              // Left / Right navigation arrows for multi-image
              if (total > 1 && _currentIndex > 0)
                Positioned(
                  left: 14,
                  top: 48,
                  bottom: 0,
                  child: Center(
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      tooltip: '上一张 (←)',
                      icon: const Icon(Icons.chevron_left, size: 28),
                      onPressed: () => _goTo(_currentIndex - 1),
                    ),
                  ),
                ),
              if (total > 1 && _currentIndex < total - 1)
                Positioned(
                  right: 14,
                  top: 48,
                  bottom: 0,
                  child: Center(
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      tooltip: '下一张 (→)',
                      icon: const Icon(Icons.chevron_right, size: 28),
                      onPressed: () => _goTo(_currentIndex + 1),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
