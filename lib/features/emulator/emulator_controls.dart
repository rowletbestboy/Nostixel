import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/models/emulator_input.dart';

enum EmulatorControlGroup { all, left, right }

class EmulatorControls extends StatelessWidget {
  const EmulatorControls({
    required this.pressedButtons,
    required this.onButtonChanged,
    this.overlay = false,
    this.overlayGroup = EmulatorControlGroup.all,
    this.leftHanded = false,
    this.scale = 1,
    this.opacity = 1,
    super.key,
  });

  final Set<EmulatorInputButton> pressedButtons;
  final void Function(EmulatorInputButton button, bool pressed) onButtonChanged;
  final bool overlay;
  final EmulatorControlGroup overlayGroup;
  final bool leftHanded;
  final double scale;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dpadButtonSize =
            (constraints.maxWidth < 340 ? 48.0 : 50.0) * scale;
        final faceButtonSize =
            (constraints.maxWidth < 340 ? 56.0 : 62.0) * scale;

        if (overlay) {
          final compact = constraints.maxWidth < 340;
          final shoulderWidth = (compact ? 56.0 : 76.0) * scale;
          final utilityWidth = (compact ? 52.0 : 82.0) * scale;

          if (overlayGroup == EmulatorControlGroup.left) {
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  left: 0,
                  top: 4,
                  child: _InputButton(
                    button: EmulatorInputButton.l,
                    label: 'L',
                    icon: Icons.keyboard_double_arrow_left_rounded,
                    pressed: pressedButtons.contains(EmulatorInputButton.l),
                    width: shoulderWidth,
                    height: 44 * scale,
                    opacity: opacity,
                    onButtonChanged: onButtonChanged,
                  ),
                ),
                Positioned(
                  left: 0,
                  bottom: 4,
                  child: _DirectionalPad(
                    buttonSize: dpadButtonSize,
                    pressedButtons: pressedButtons,
                    opacity: opacity,
                    onButtonChanged: onButtonChanged,
                  ),
                ),
              ],
            );
          }

          if (overlayGroup == EmulatorControlGroup.right) {
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  right: 0,
                  top: 4,
                  child: _InputButton(
                    button: EmulatorInputButton.r,
                    label: 'R',
                    icon: Icons.keyboard_double_arrow_right_rounded,
                    pressed: pressedButtons.contains(EmulatorInputButton.r),
                    width: shoulderWidth,
                    height: 44 * scale,
                    opacity: opacity,
                    onButtonChanged: onButtonChanged,
                  ),
                ),
                Positioned(
                  top: 4,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _InputButton(
                        button: EmulatorInputButton.select,
                        label: 'SELECT',
                        icon: Icons.remove_rounded,
                        pressed: pressedButtons.contains(
                          EmulatorInputButton.select,
                        ),
                        width: utilityWidth * 0.76,
                        height: 40 * scale,
                        opacity: opacity,
                        onButtonChanged: onButtonChanged,
                      ),
                      SizedBox(width: 4 * scale),
                      _InputButton(
                        button: EmulatorInputButton.start,
                        label: 'START',
                        icon: Icons.play_arrow_rounded,
                        pressed: pressedButtons.contains(
                          EmulatorInputButton.start,
                        ),
                        width: utilityWidth * 0.76,
                        height: 40 * scale,
                        opacity: opacity,
                        onButtonChanged: onButtonChanged,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 4,
                  child: Row(
                    children: [
                      _InputButton(
                        button: EmulatorInputButton.b,
                        label: 'B',
                        icon: Icons.circle_rounded,
                        pressed: pressedButtons.contains(EmulatorInputButton.b),
                        width: faceButtonSize,
                        height: faceButtonSize,
                        round: true,
                        opacity: opacity,
                        onButtonChanged: onButtonChanged,
                      ),
                      SizedBox(width: 4 * scale),
                      _InputButton(
                        button: EmulatorInputButton.a,
                        label: 'A',
                        icon: Icons.circle_rounded,
                        pressed: pressedButtons.contains(EmulatorInputButton.a),
                        width: faceButtonSize,
                        height: faceButtonSize,
                        round: true,
                        opacity: opacity,
                        onButtonChanged: onButtonChanged,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: 12,
                top: 12,
                child: _InputButton(
                  button: EmulatorInputButton.l,
                  label: 'L',
                  icon: Icons.keyboard_double_arrow_left_rounded,
                  pressed: pressedButtons.contains(EmulatorInputButton.l),
                  width: shoulderWidth,
                  height: 48,
                  opacity: opacity,
                  onButtonChanged: onButtonChanged,
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: _InputButton(
                  button: EmulatorInputButton.r,
                  label: 'R',
                  icon: Icons.keyboard_double_arrow_right_rounded,
                  pressed: pressedButtons.contains(EmulatorInputButton.r),
                  width: shoulderWidth,
                  height: 48,
                  opacity: opacity,
                  onButtonChanged: onButtonChanged,
                ),
              ),
              Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _InputButton(
                      button: EmulatorInputButton.select,
                      label: 'SELECT',
                      icon: Icons.remove_rounded,
                      pressed: pressedButtons.contains(
                        EmulatorInputButton.select,
                      ),
                      width: utilityWidth,
                      height: 42,
                      opacity: opacity,
                      onButtonChanged: onButtonChanged,
                    ),
                    const SizedBox(width: 8),
                    _InputButton(
                      button: EmulatorInputButton.start,
                      label: 'START',
                      icon: Icons.play_arrow_rounded,
                      pressed: pressedButtons.contains(
                        EmulatorInputButton.start,
                      ),
                      width: utilityWidth,
                      height: 42,
                      opacity: opacity,
                      onButtonChanged: onButtonChanged,
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: _DirectionalPad(
                  buttonSize: dpadButtonSize,
                  pressedButtons: pressedButtons,
                  opacity: opacity,
                  onButtonChanged: onButtonChanged,
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Row(
                  children: [
                    _InputButton(
                      button: EmulatorInputButton.b,
                      label: 'B',
                      icon: Icons.circle_rounded,
                      pressed: pressedButtons.contains(EmulatorInputButton.b),
                      width: faceButtonSize,
                      height: faceButtonSize,
                      round: true,
                      opacity: opacity,
                      onButtonChanged: onButtonChanged,
                    ),
                    const SizedBox(width: 8),
                    _InputButton(
                      button: EmulatorInputButton.a,
                      label: 'A',
                      icon: Icons.circle_rounded,
                      pressed: pressedButtons.contains(EmulatorInputButton.a),
                      width: faceButtonSize,
                      height: faceButtonSize,
                      round: true,
                      opacity: opacity,
                      onButtonChanged: onButtonChanged,
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _InputButton(
                  button: EmulatorInputButton.l,
                  label: 'L',
                  icon: Icons.keyboard_double_arrow_left_rounded,
                  pressed: pressedButtons.contains(EmulatorInputButton.l),
                  width: 76 * scale,
                  height: 48 * scale,
                  opacity: opacity,
                  onButtonChanged: onButtonChanged,
                ),
                _InputButton(
                  button: EmulatorInputButton.r,
                  label: 'R',
                  icon: Icons.keyboard_double_arrow_right_rounded,
                  pressed: pressedButtons.contains(EmulatorInputButton.r),
                  width: 76 * scale,
                  height: 48 * scale,
                  opacity: opacity,
                  onButtonChanged: onButtonChanged,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (!leftHanded) ...[
                  _DirectionalPad(
                    buttonSize: dpadButtonSize,
                    pressedButtons: pressedButtons,
                    opacity: opacity,
                    onButtonChanged: onButtonChanged,
                  ),
                  _faceButtons(faceButtonSize),
                ] else ...[
                  _faceButtons(faceButtonSize),
                  _DirectionalPad(
                    buttonSize: dpadButtonSize,
                    pressedButtons: pressedButtons,
                    opacity: opacity,
                    onButtonChanged: onButtonChanged,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _InputButton(
                  button: EmulatorInputButton.select,
                  label: 'SELECT',
                  icon: Icons.remove_rounded,
                  pressed: pressedButtons.contains(EmulatorInputButton.select),
                  width: 82,
                  height: 48,
                  opacity: opacity,
                  onButtonChanged: onButtonChanged,
                ),
                const SizedBox(width: 12),
                _InputButton(
                  button: EmulatorInputButton.start,
                  label: 'START',
                  icon: Icons.play_arrow_rounded,
                  pressed: pressedButtons.contains(EmulatorInputButton.start),
                  width: 82,
                  height: 48,
                  opacity: opacity,
                  onButtonChanged: onButtonChanged,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _faceButtons(double faceButtonSize) => Row(
    children: [
      _InputButton(
        button: EmulatorInputButton.a,
        label: 'A',
        icon: Icons.circle_rounded,
        pressed: pressedButtons.contains(EmulatorInputButton.a),
        width: faceButtonSize,
        height: faceButtonSize,
        round: true,
        opacity: opacity,
        onButtonChanged: onButtonChanged,
      ),
      const SizedBox(width: 8),
      _InputButton(
        button: EmulatorInputButton.b,
        label: 'B',
        icon: Icons.circle_rounded,
        pressed: pressedButtons.contains(EmulatorInputButton.b),
        width: faceButtonSize,
        height: faceButtonSize,
        round: true,
        opacity: opacity,
        onButtonChanged: onButtonChanged,
      ),
    ],
  );
}

class _DirectionalPad extends StatelessWidget {
  const _DirectionalPad({
    required this.buttonSize,
    required this.pressedButtons,
    required this.onButtonChanged,
    required this.opacity,
  });

  final double buttonSize;
  final Set<EmulatorInputButton> pressedButtons;
  final void Function(EmulatorInputButton button, bool pressed) onButtonChanged;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF0B1020).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gray.withValues(alpha: 0.22)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _direction(
              EmulatorInputButton.up,
              Icons.arrow_upward_rounded,
              'D-pad up',
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _direction(
                  EmulatorInputButton.left,
                  Icons.arrow_left_rounded,
                  'D-pad left',
                ),
                SizedBox(
                  width: buttonSize,
                  height: buttonSize,
                  child: Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.gray,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                _direction(
                  EmulatorInputButton.right,
                  Icons.arrow_right_rounded,
                  'D-pad right',
                ),
              ],
            ),
            _direction(
              EmulatorInputButton.down,
              Icons.arrow_downward_rounded,
              'D-pad down',
            ),
          ],
        ),
      ),
    );
  }

  Widget _direction(EmulatorInputButton button, IconData icon, String label) {
    return _InputButton(
      button: button,
      label: label,
      icon: icon,
      pressed: pressedButtons.contains(button),
      width: buttonSize,
      height: buttonSize,
      opacity: opacity,
      onButtonChanged: onButtonChanged,
    );
  }
}

class _InputButton extends StatelessWidget {
  const _InputButton({
    required this.button,
    required this.label,
    required this.icon,
    required this.pressed,
    required this.width,
    required this.height,
    required this.opacity,
    required this.onButtonChanged,
    this.round = false,
  });

  final EmulatorInputButton button;
  final String label;
  final IconData icon;
  final bool pressed;
  final double width;
  final double height;
  final double opacity;
  final bool round;
  final void Function(EmulatorInputButton button, bool pressed) onButtonChanged;

  @override
  Widget build(BuildContext context) {
    final color = pressed ? AppColors.teal : AppColors.violet;

    return Opacity(
      opacity: opacity,
      child: Semantics(
        key: ValueKey('gba-${button.name}'),
        label: label,
        button: true,
        toggled: pressed,
        onTap: () {
          onButtonChanged(button, true);
          onButtonChanged(button, false);
        },
        child: ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => onButtonChanged(button, true),
            onTapUp: (_) => onButtonChanged(button, false),
            onTapCancel: () => onButtonChanged(button, false),
            child: SizedBox(
              width: width,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: pressed ? 0.28 : 0.12),
                  borderRadius: round
                      ? BorderRadius.circular(height / 2)
                      : BorderRadius.circular(14),
                  border: Border.all(
                    color: color.withValues(alpha: pressed ? 0.95 : 0.6),
                  ),
                ),
                child: Center(
                  child: round
                      ? Text(
                          label,
                          style: TextStyle(
                            color: pressed ? AppColors.white : color,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : Icon(
                          icon,
                          size: label.length > 1 ? 18 : 24,
                          color: pressed ? AppColors.white : color,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
