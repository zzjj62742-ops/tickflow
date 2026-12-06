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
  bool _isHovered = false;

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
    final screen = MediaQuery.of(context).size;
    final dialogW = (screen.width * 0.72).clamp(320.0, 760.0);
    final dialogH = (screen.height * 0.74).clamp(320.0, 540.0);

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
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
          width: dialogW,
          height: dialogH,
          child: Stack(
            children: [
              // Main image viewer with hover-reveal Copy button at bottom-right
              Positioned.fill(
                top: 46,
                child: MouseRegion(
                  onEnter: (_) => setState(() => _isHovered = true),
                  onExit: (_) => setState(() => _isHovered = false),
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: _pageCtrl,
                        itemCount: total,
                        onPageChanged: (i) => setState(() => _currentIndex = i),
                        itemBuilder: (_, idx) {
                          final file = widget.files[idx];
                          return GestureDetector(
                            onSecondaryTap:
                                Platform.isWindows && widget.onCopy != null
                                    ? () => widget.onCopy!(idx)
                                    : null,
                            onLongPress:
                                !Platform.isWindows && widget.onSave != null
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
                      if (Platform.isWindows && widget.onCopy != null)
                        Positioned(
                          right: 14,
                          bottom: 14,
                          child: AnimatedOpacity(
                            opacity: _isHovered ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 160),
                            child: IgnorePointer(
                              ignoring: !_isHovered,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.black87,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => widget.onCopy!(_currentIndex),
                                icon: const Icon(Icons.copy_outlined, size: 18),
                                label: const Text(
                                  '复制图片',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Top bar: Title on left, Close button (×) on top-right
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 46,
                child: Container(
                  padding: const EdgeInsets.only(left: 16, right: 6),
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
                  left: 12,
                  top: 46,
                  bottom: 0,
                  child: Center(
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      tooltip: '上一张 (←)',
                      icon: const Icon(Icons.chevron_left, size: 26),
                      onPressed: () => _goTo(_currentIndex - 1),
                    ),
                  ),
                ),
              if (total > 1 && _currentIndex < total - 1)
                Positioned(
                  right: 12,
                  top: 46,
                  bottom: 0,
                  child: Center(
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      tooltip: '下一张 (→)',
                      icon: const Icon(Icons.chevron_right, size: 26),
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
