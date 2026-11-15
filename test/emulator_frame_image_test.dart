import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/features/emulator/emulator_frame_image.dart';

void main() {
  testWidgets('frame view uses the native image size without smoothing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 4,
            height: 2,
            child: EmulatorFrameImage(
              pixels: Uint8List.fromList([255, 0, 0, 255, 0, 255, 0, 255]),
              width: 2,
              height: 1,
              showScanlines: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    final imageWidget = tester.widget<RawImage>(find.byType(RawImage));
    expect(imageWidget.image?.width, 2);
    expect(imageWidget.image?.height, 1);
    expect(imageWidget.filterQuality, FilterQuality.none);
  });

  testWidgets('reports image decode duration', (tester) async {
    Duration? decodeDuration;

    await tester.pumpWidget(
      MaterialApp(
        home: EmulatorFrameImage(
          pixels: Uint8List.fromList([255, 0, 0, 255, 0, 255, 0, 255]),
          width: 2,
          height: 1,
          showScanlines: false,
          onDecodeDuration: (duration) => decodeDuration = duration,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    expect(decodeDuration, isNotNull);
    expect(decodeDuration, greaterThanOrEqualTo(Duration.zero));
  });
}
