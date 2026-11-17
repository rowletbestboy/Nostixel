#pragma once

#include <mgba/core/cheats.h>

inline void nostixel_disable_and_clear_cheat_sets(mCheatDevice* device) {
  for (size_t i = 0; i < mCheatSetsSize(&device->cheats); ++i) {
    auto* set = *mCheatSetsGetPointer(&device->cheats, i);
    set->enabled = false;
    mCheatRefresh(device, set);
  }
  mCheatDeviceClear(device);
}
