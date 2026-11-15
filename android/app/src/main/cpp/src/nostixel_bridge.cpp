#include "nostixel_ffi.h"

#include <mgba/core/core.h>
#include <mgba/gba/core.h>

#include <algorithm>
#include <chrono>
#include <cstring>
#include <string>
#include <vector>

using PerformanceClock = std::chrono::steady_clock;

struct NostixelContext {
  std::string lastError;
  std::string romPath;
  mCore* core = nullptr;
  bool initialized = false;
  std::vector<mColor> videoBuffer;
  std::vector<uint8_t> frameBuffer;
  unsigned frameWidth = 0;
  unsigned frameHeight = 0;
  size_t frameStride = 0;
  NostixelPerformanceStats performanceStats{};
  bool performanceStatsEnabled = false;

  ~NostixelContext() {
    if (core != nullptr) {
      core->deinit(core);
      core = nullptr;
    }
  }

  void updateFrameBuffer(bool collectFrameStats = false) {
    if (core == nullptr) {
      return;
    }

    unsigned width = 0;
    unsigned height = 0;
    core->currentVideoSize(core, &width, &height);
    if (width == 0 || height == 0) {
      return;
    }

    const void* pixels = nullptr;
    size_t stride = 0;
    core->getPixels(core, &pixels, &stride);
    if (pixels == nullptr) {
      return;
    }

    const size_t pixelCount = width * height;
    frameWidth = width;
    frameHeight = height;
    frameStride = width * 4U;
    frameBuffer.resize(pixelCount * 4U);

    const uint32_t* src = static_cast<const uint32_t*>(pixels);
    const size_t srcStridePixels = stride;
    const auto conversionStart = collectFrameStats
                                    ? PerformanceClock::now()
                                    : PerformanceClock::time_point{};

    for (unsigned y = 0; y < height; ++y) {
      for (unsigned x = 0; x < width; ++x) {
        const size_t index = y * width + x;
        const uint32_t color = src[y * srcStridePixels + x];
        const size_t offset = index * 4U;
        frameBuffer[offset + 0] = (color & 0xFF);
        frameBuffer[offset + 1] = ((color >> 8) & 0xFF);
        frameBuffer[offset + 2] = ((color >> 16) & 0xFF);
        frameBuffer[offset + 3] = 0xFF;
      }
    }

    if (collectFrameStats) {
      const auto elapsed =
          std::chrono::duration_cast<std::chrono::microseconds>(
              PerformanceClock::now() - conversionStart)
              .count();
      performanceStats.conversionTotalMicros +=
          static_cast<uint64_t>(elapsed);
      performanceStats.conversionMaxMicros = std::max(
          performanceStats.conversionMaxMicros, static_cast<uint64_t>(elapsed));
    }
  }
};

static void set_error(NostixelContext* state, const std::string& message) {
  if (state == nullptr) {
    return;
  }
  state->lastError = message;
}

extern "C" {
int nostixel_ffi_version() {
  return 7;
}

void* nostixel_create_context() {
  return new NostixelContext();
}

void nostixel_destroy_context(void* context) {
  if (context != nullptr) {
    delete static_cast<NostixelContext*>(context);
  }
}

int nostixel_initialize(void* context, const char* romPath,
                        const char* savePath) {
  if (context == nullptr) {
    return -1;
  }

  auto* state = static_cast<NostixelContext*>(context);
  const bool collectPerformanceStats = state->performanceStatsEnabled;
  const auto initializationStart = collectPerformanceStats
                                      ? PerformanceClock::now()
                                      : PerformanceClock::time_point{};
  if (romPath == nullptr || romPath[0] == '\0' || savePath == nullptr ||
      savePath[0] == '\0') {
    set_error(state, "ROM path or cartridge save path is invalid");
    return -1;
  }

  if (state->core != nullptr) {
    state->core->deinit(state->core);
    state->core = nullptr;
  }

  state->frameBuffer.clear();
  state->frameWidth = 0;
  state->frameHeight = 0;
  state->frameStride = 0;

  state->core = mCoreCreate(mPLATFORM_GBA);
  if (state->core == nullptr) {
    state->initialized = false;
    set_error(state, "Core creation failed");
    return -1;
  }

  if (!state->core->init(state->core)) {
    state->core->deinit(state->core);
    state->core = nullptr;
    state->initialized = false;
    set_error(state, "Core initialization failed");
    return -1;
  }

  mCoreInitConfig(state->core, nullptr);
  unsigned videoWidth = 0;
  unsigned videoHeight = 0;
  state->core->baseVideoSize(state->core, &videoWidth, &videoHeight);
  if (videoWidth == 0 || videoHeight == 0) {
    state->core->deinit(state->core);
    state->core = nullptr;
    state->initialized = false;
    set_error(state, "Core reported invalid video dimensions");
    return -1;
  }
  state->videoBuffer.resize(static_cast<size_t>(videoWidth) * videoHeight);
  state->core->setVideoBuffer(state->core, state->videoBuffer.data(),
                              videoWidth);

  if (!mCoreLoadFile(state->core, romPath)) {
    state->core->deinit(state->core);
    state->core = nullptr;
    state->initialized = false;
    set_error(state, std::string("Failed to load ROM: ") + romPath);
    return -1;
  }

  if (!mCoreLoadSaveFile(state->core, savePath, false)) {
    state->core->deinit(state->core);
    state->core = nullptr;
    state->initialized = false;
    set_error(state, "Failed to open cartridge save file");
    return -1;
  }

  state->core->reset(state->core);
  state->romPath = romPath;
  state->initialized = true;
  state->updateFrameBuffer();
  if (collectPerformanceStats) {
    state->performanceStats.initializationMicros +=
        static_cast<uint64_t>(
            std::chrono::duration_cast<std::chrono::microseconds>(
                PerformanceClock::now() - initializationStart)
                .count());
  }
  set_error(state, "mGBA core ready");
  return 0;
}

int nostixel_step(void* context) {
  if (context == nullptr) {
    return -1;
  }

  auto* state = static_cast<NostixelContext*>(context);
  if (!state->initialized || state->core == nullptr) {
    set_error(state, "ROM not initialized");
    return -1;
  }

  const bool collectPerformanceStats = state->performanceStatsEnabled;
  const auto runFrameStart = collectPerformanceStats
                                 ? PerformanceClock::now()
                                 : PerformanceClock::time_point{};
  state->core->runFrame(state->core);
  if (collectPerformanceStats) {
    const auto runFrameMicros =
        static_cast<uint64_t>(
            std::chrono::duration_cast<std::chrono::microseconds>(
                PerformanceClock::now() - runFrameStart)
                .count());
    state->performanceStats.frameCount++;
    state->performanceStats.runFrameTotalMicros += runFrameMicros;
    state->performanceStats.runFrameMaxMicros =
        std::max(state->performanceStats.runFrameMaxMicros, runFrameMicros);
  }
  state->updateFrameBuffer(collectPerformanceStats);
  set_error(state, "Frame stepped");
  return 0;
}

int nostixel_read_performance_stats(void* context,
                                    NostixelPerformanceStats* output) {
  if (context == nullptr || output == nullptr) {
    return -1;
  }

  auto* state = static_cast<NostixelContext*>(context);
  *output = state->performanceStats;
  state->performanceStats = {};
  return 0;
}

void nostixel_set_performance_stats_enabled(void* context, int enabled) {
  if (context == nullptr) {
    return;
  }

  auto* state = static_cast<NostixelContext*>(context);
  state->performanceStats = {};
  state->performanceStatsEnabled = enabled != 0;
}

void nostixel_set_keys(void* context, uint32_t keys) {
  if (context == nullptr) {
    return;
  }

  auto* state = static_cast<NostixelContext*>(context);
  if (!state->initialized || state->core == nullptr) {
    set_error(state, "ROM not initialized");
    return;
  }

  state->core->setKeys(state->core, keys);
  set_error(state, "Input state updated");
}

size_t nostixel_state_size(void* context) {
  if (context == nullptr) {
    return 0;
  }

  auto* state = static_cast<NostixelContext*>(context);
  if (!state->initialized || state->core == nullptr) {
    set_error(state, "ROM not initialized");
    return 0;
  }

  return state->core->stateSize(state->core);
}

int nostixel_save_state(void* context, uint8_t* output,
                        size_t outputSize) {
  if (context == nullptr) {
    return -1;
  }

  auto* state = static_cast<NostixelContext*>(context);
  if (!state->initialized || state->core == nullptr) {
    set_error(state, "ROM not initialized");
    return -1;
  }
  if (output == nullptr) {
    set_error(state, "Save state output buffer is null");
    return -1;
  }

  const size_t requiredSize = state->core->stateSize(state->core);
  if (requiredSize == 0 || outputSize != requiredSize) {
    set_error(state, "Save state buffer size mismatch");
    return -1;
  }
  if (!state->core->saveState(state->core, output)) {
    set_error(state, "mGBA failed to serialize the save state");
    return -1;
  }

  set_error(state, "Save state captured");
  return 0;
}

int nostixel_load_state(void* context, const uint8_t* stateData,
                        size_t stateSize) {
  if (context == nullptr) {
    return -1;
  }

  auto* state = static_cast<NostixelContext*>(context);
  if (!state->initialized || state->core == nullptr) {
    set_error(state, "ROM not initialized");
    return -1;
  }
  if (stateData == nullptr) {
    set_error(state, "Save state data is null");
    return -1;
  }

  const size_t expectedSize = state->core->stateSize(state->core);
  if (expectedSize == 0 || stateSize != expectedSize) {
    set_error(state, "Save state is incompatible with the loaded core");
    return -1;
  }
  if (!state->core->loadState(state->core, stateData)) {
    set_error(state, "mGBA rejected the save state");
    return -1;
  }

  state->updateFrameBuffer();
  set_error(state, "Save state loaded");
  return 0;
}

int nostixel_frame_width(void* context) {
  if (context == nullptr) {
    return 0;
  }
  return static_cast<int>(static_cast<NostixelContext*>(context)->frameWidth);
}

int nostixel_frame_height(void* context) {
  if (context == nullptr) {
    return 0;
  }
  return static_cast<int>(static_cast<NostixelContext*>(context)->frameHeight);
}

int nostixel_frame_stride(void* context) {
  if (context == nullptr) {
    return 0;
  }
  return static_cast<int>(static_cast<NostixelContext*>(context)->frameStride);
}

const uint8_t* nostixel_frame_data(void* context) {
  if (context == nullptr) {
    return nullptr;
  }
  auto* state = static_cast<NostixelContext*>(context);
  return state->frameBuffer.empty() ? nullptr : state->frameBuffer.data();
}

const char* nostixel_last_error(void* context) {
  if (context == nullptr) {
    return "bridge not available";
  }

  auto* state = static_cast<NostixelContext*>(context);
  return state->lastError.c_str();
}
}
