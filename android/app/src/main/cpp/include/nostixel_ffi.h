#pragma once

#include <stddef.h>
#include <stdint.h>

extern "C" {
typedef struct {
  uint64_t initializationMicros;
  uint64_t frameCount;
  uint64_t runFrameTotalMicros;
  uint64_t runFrameMaxMicros;
  uint64_t conversionTotalMicros;
  uint64_t conversionMaxMicros;
} NostixelPerformanceStats;

void* nostixel_create_context();
void nostixel_destroy_context(void* context);
int nostixel_initialize(void* context, const char* romPath, const char* savePath);
int nostixel_step(void* context);
int nostixel_read_performance_stats(void* context,
                                    NostixelPerformanceStats* output);
void nostixel_set_performance_stats_enabled(void* context, int enabled);
void nostixel_set_keys(void* context, uint32_t keys);
size_t nostixel_state_size(void* context);
int nostixel_save_state(void* context, uint8_t* output, size_t outputSize);
int nostixel_load_state(void* context, const uint8_t* state, size_t stateSize);
int nostixel_reset(void* context);
int nostixel_audio_info(void* context, uint32_t* sampleRate,
                        uint32_t* channels);
int nostixel_read_audio_samples(void* context, int16_t* output,
                                size_t maxFrames, size_t* framesRead);
int nostixel_clear_cheats(void* context);
int nostixel_add_cheat(void* context, const char* name, const char* code,
                       int enabled);
int nostixel_enable_cheats(void* context, int enabled);
int nostixel_replace_cheats(void* context, const char* const* names,
                            const char* const* codes,
                            const int32_t* cheatEnabled, size_t count,
                            int masterEnabled);
int nostixel_frame_width(void* context);
int nostixel_frame_height(void* context);
int nostixel_frame_stride(void* context);
const uint8_t* nostixel_frame_data(void* context);
const char* nostixel_last_error(void* context);
int nostixel_ffi_version();
}
