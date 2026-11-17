import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/features/emulator/emulator_frame_loop.dart';

void main() {
  testWidgets('runs configured frame multiplier while loaded and resumed', (
    tester,
  ) async {
    var frameCount = 0;
    final loop = EmulatorFrameLoop(onFrame: () => frameCount++);

    expect(() => loop.setSpeedMultiplier(5), throwsArgumentError);
    loop.setSpeedMultiplier(3);
    loop.setLoaded(true);
    await tester.pump(const Duration(milliseconds: 18));
    expect(frameCount, 3);

    loop.setResumed(false);
    await tester.pump(const Duration(milliseconds: 52));
    expect(frameCount, 3);

    loop.dispose();
  });

  testWidgets('frame loop advances only while loaded and foregrounded', (
    tester,
  ) async {
    var frameCount = 0;
    final loop = EmulatorFrameLoop(onFrame: () => frameCount++);

    loop.setLoaded(true);
    await tester.pump(const Duration(milliseconds: 52));
    expect(frameCount, 3);

    loop.setResumed(false);
    await tester.pump(const Duration(milliseconds: 52));
    expect(frameCount, 3);

    loop.setResumed(true);
    await tester.pump(const Duration(milliseconds: 35));
    expect(frameCount, 5);

    loop.setLoaded(false);
    await tester.pump(const Duration(milliseconds: 52));
    expect(frameCount, 5);

    loop.dispose();
  });
}
