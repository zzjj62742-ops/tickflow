import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ImageViewerPage extends StatefulWidget {
  final List<File> files;
  final List<String> titles;
  final int initialIndex;
  final Future<void> Function(int index)? onSave;
  final Future<void> Function(int index)? onCopy;

  const ImageViewerPage({
    super.key,
    required this.files,
    required this.titles,
    this.initialIndex = 0,
    this.onSave,
    this.onCopy,
  });

  @override
  State<ImageViewerPage> createState() => _ImageViewerPageState();
}

class _ImageViewerPageState extends State<ImageViewerPage> {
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

    return Focus(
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
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black87,
          foregroundColor: Colors.white,
          title: Text(
            total > 1 ? '(${_currentIndex + 1}/$total) $title' : title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            if (widget.onCopy != null)
              IconButton(
                tooltip: '复制图片',
                icon: const Icon(Icons.copy_outlined),
                onPressed: () => widget.onCopy!(_currentIndex),
              ),
            if (widget.onSave != null)
              IconButton(
                tooltip: '下载保存',
                icon: const Icon(Icons.download_outlined),
                onPressed: () => widget.onSave!(_currentIndex),
              ),
          ],
        ),
        body: Stack(
          children: [
            PageView.builder(
              controller: _pageCtrl,
              itemCount: total,
              onPageChanged: (i) => setState(() => _currentIndex = i),
              itemBuilder: (_, idx) {
                final file = widget.files[idx];
                return Center(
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
                );
              },
            ),
            if (total > 1 && _currentIndex > 0)
              Positioned(
                left: 12,
                top: 0,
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
                right: 12,
                top: 0,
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
    );
  }
}
