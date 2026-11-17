import 'package:flutter/services.dart';

abstract interface class PlayerSystemUi {
  Future<void> enterImmersive();
  Future<void> restore();
}

class SystemPlayerSystemUi implements PlayerSystemUi {
  @override
  Future<void> enterImmersive() => SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  @override
  Future<void> restore() => SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
  );
}
