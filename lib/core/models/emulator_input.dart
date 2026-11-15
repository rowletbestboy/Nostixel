enum EmulatorInputButton {
  a,
  b,
  select,
  start,
  right,
  left,
  up,
  down,
  r,
  l;

  int get bitValue => 1 << index;

  static int maskFor(Iterable<EmulatorInputButton> pressedButtons) {
    var mask = 0;
    for (final button in pressedButtons) {
      mask |= button.bitValue;
    }
    return mask;
  }
}
