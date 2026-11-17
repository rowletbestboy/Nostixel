import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';
import 'player_menu.dart';

class EmulatorPlayerLayout extends StatelessWidget {
  const EmulatorPlayerLayout({
    required this.frame,
    required this.controls,
    required this.leftControls,
    required this.rightControls,
    required this.settings,
    required this.onMenu,
    this.centerControls,
    this.fastForwardEnabled = false,
    this.preserveAspectRatio = true,
    super.key,
  });

  final Widget frame;
  final Widget controls;
  final Widget leftControls;
  final Widget rightControls;
  final Widget? centerControls;
  final AppSettings settings;
  final ValueChanged<PlayerMenuAction> onMenu;
  final bool fastForwardEnabled;
  final bool preserveAspectRatio;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape = constraints.maxWidth > constraints.maxHeight;
        final left = settings.leftHandedControls ? rightControls : leftControls;
        final right = settings.leftHandedControls ? leftControls : rightControls;
        final center = centerControls;
        return Stack(
          children: [
            if (landscape)
              _landscape(constraints, left, right)
            else
              _portrait(constraints),
            if (landscape && center != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 32,
                child: SizedBox(height: 40, child: center),
              ),
            if (landscape)
              Positioned(
                top: 4,
                left: 0,
                right: 0,
                child: Center(
                  child: PlayerMenu(
                    onAction: onMenu,
                    fastForwardEnabled: fastForwardEnabled,
                  ),
                ),
              )
            else
              Positioned(
                top: 4,
                right: 4,
                child: PlayerMenu(
                  onAction: onMenu,
                  fastForwardEnabled: fastForwardEnabled,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _portrait(BoxConstraints constraints) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 48, 0, 12),
      child: Column(
        children: [
          Expanded(
            flex: 5,
            child: Center(
              child: _boundedFrame(
                constraints.maxWidth,
                constraints.maxHeight * 0.62,
                preserveAspectRatio,
              ),
            ),
          ),
          const SizedBox(height: 8),
          controls,
        ],
      ),
    );
  }

  Widget _landscape(
    BoxConstraints constraints,
    Widget leftControls,
    Widget rightControls,
  ) {
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              SizedBox(width: 164, child: leftControls),
              Expanded(
                child: Center(
                  child: _boundedFrame(
                    constraints.maxWidth - 164 * 2,
                    constraints.maxHeight,
                    false,
                  ),
                ),
              ),
              SizedBox(width: 164, child: rightControls),
            ],
          ),
        ),
      ],
    );
  }

  Widget _boundedFrame(
    double maxWidth,
    double maxHeight,
    bool preserveAspectRatio,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth < maxWidth
            ? constraints.maxWidth
            : maxWidth;
        final availableHeight = constraints.maxHeight < maxHeight
            ? constraints.maxHeight
            : maxHeight;
        if (!preserveAspectRatio) {
          return SizedBox(
            width: availableWidth,
            height: availableHeight,
            child: frame,
          );
        }
        final width = availableWidth < availableHeight * 1.5
            ? availableWidth
            : availableHeight * 1.5;
        return SizedBox(
          width: width,
          child: AspectRatio(aspectRatio: 3 / 2, child: frame),
        );
      },
    );
  }
}
