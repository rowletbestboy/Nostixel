#include "nostixel_cheat_cleanup.h"

#include <cstdlib>

namespace {

bool refreshedDisabledSet = false;

void recordRefresh(mCheatSet* set, mCheatDevice*) {
  refreshedDisabledSet = !set->enabled;
}

}  // namespace

int main() {
  auto* device = static_cast<mCheatDevice*>(
      std::calloc(1, sizeof(mCheatDevice)));
  if (device == nullptr) return 1;
  mCheatDeviceCreate(device);

  auto* set = static_cast<mCheatSet*>(std::calloc(1, sizeof(mCheatSet)));
  if (set == nullptr) {
    mCheatDeviceDestroy(device);
    return 2;
  }
  mCheatSetInit(set, "ROM patch");
  set->refresh = recordRefresh;
  mCheatAddSet(device, set);

  nostixel_disable_and_clear_cheat_sets(device);
  const bool clearedAndRefreshed =
      refreshedDisabledSet && mCheatSetsSize(&device->cheats) == 0;
  mCheatDeviceDestroy(device);
  return clearedAndRefreshed ? 0 : 3;
}
