import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';

class EmulatorFrameImage extends StatefulWidget {
  const EmulatorFrameImage({
    required this.pixels,
    required this.width,
    required this.height,
    this.showScanlines = false,
    this.pixelFilterMode = PixelFilterMode.sharp,
    this.onDecodeDuration,
    super.key,
  });

  final Uint8List pixels;
  final int width;
  final int height;
  final bool showScanlines;
  final PixelFilterMode pixelFilterMode;
  final ValueChanged<Duration>? onDecodeDuration;

  @override
  State<EmulatorFrameImage> createState() => _EmulatorFrameImageState();
}

class _EmulatorFrameImageState extends State<EmulatorFrameImage> {
  ui.Image? _image;
  int _decodeGeneration = 0;

  @override
  void initState() {
    super.initState();
    _decodePixels();
  }

  @override
  void didUpdateWidget(covariant EmulatorFrameImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pixels != widget.pixels ||
        oldWidget.width != widget.width ||
        oldWidget.height != widget.height) {
      _decodePixels();
    }
  }

  Future<void> _decodePixels() async {
    final generation = ++_decodeGeneration;
    final width = widget.width;
    final height = widget.height;
    if (width <= 0 ||
        height <= 0 ||
        widget.pixels.length != width * height * 4) {
      return;
    }

    final onDecodeDuration = widget.onDecodeDuration;
    final stopwatch = onDecodeDuration == null ? null : Stopwatch();
    stopwatch?.start();
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(widget.pixels);
      try {
        final descriptor = ui.ImageDescriptor.raw(
          buffer,
          width: width,
          height: height,
          pixelFormat: ui.PixelFormat.rgba8888,
        );
        try {
          final codec = await descriptor.instantiateCodec();
          try {
            final frame = await codec.getNextFrame();
            final decodedImage = frame.image;
            if (!mounted || generation != _decodeGeneration) {
              decodedImage.dispose();
              return;
            }

            final previousImage = _image;
            setState(() => _image = decodedImage);
            if (previousImage != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                previousImage.dispose();
              });
            }
          } finally {
            codec.dispose();
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
    } finally {
      if (stopwatch != null) {
        stopwatch.stop();
        onDecodeDuration?.call(stopwatch.elapsed);
      }
    }
  }

  @override
  void dispose() {
    _decodeGeneration++;
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_image != null)
            RawImage(
              image: _image,
              fit: BoxFit.fill,
              filterQuality: widget.pixelFilterMode == PixelFilterMode.sharp
                  ? FilterQuality.none
                  : FilterQuality.medium,
            ),
          if (widget.showScanlines)
            const CustomPaint(painter: _ScanlinePainter()),
        ],
      ),
    );
  }
}

class _ScanlinePainter extends CustomPainter {
  const _ScanlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.12);
    final lineHeight = size.height / 160;
    for (var y = 0; y < 160; y += 2) {
      canvas.drawRect(
        Rect.fromLTWH(0, y * lineHeight, size.width, lineHeight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter oldDelegate) => false;
}
