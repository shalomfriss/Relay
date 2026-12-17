#ifndef RelayDSP_h
#define RelayDSP_h

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum { RelayModuleLimit = 48, RelayParameterLimit = 8, RelayPortLimit = 4, RelayStepCount = 8,
       RelayScopeCount = 192, RelayDrumSteps = 16 };
typedef enum RelayKind {
    RelayOsc, RelayNoise, RelayFilter, RelayVCA, RelayADSR, RelayLFO,
    RelayClock, RelaySequencer, RelayMixer, RelayAttenuverter, RelayMultiple,
    RelayHold, RelayQuantizer, RelaySlew, RelayRing, RelayDelay, RelayReverb,
    RelayDrive, RelayOutput, RelayScope, RelayKeyboard, RelayDivider, RelayLogic, RelayComparator, RelayFollower, RelayDrums, RelayString
} RelayKind;

typedef struct RelayDSP RelayDSP;
RelayDSP *relay_create(double sampleRate);
void relay_destroy(RelayDSP *dsp);

// These functions are called by one control thread. Only publish crosses into the render thread.
void relay_begin(RelayDSP *dsp);
void relay_module(RelayDSP *dsp, int slot, RelayKind kind, uint64_t identity, int smoothMask);
void relay_parameter(RelayDSP *dsp, int slot, int parameter, float value);
void relay_route(RelayDSP *dsp, int slot, int input, int sourceSlot, int output);
void relay_step(RelayDSP *dsp, int slot, int step, int semitones, int enabled);
void relay_pattern(RelayDSP *dsp, int slot, int lane, uint16_t hits, uint16_t accents);
void relay_publish(RelayDSP *dsp);
void relay_transport(RelayDSP *dsp, int running, float bpm);
void relay_note(RelayDSP *dsp, int midiNote, int velocity);

void relay_render(RelayDSP *dsp, float *left, float *right, uint32_t frames);
void relay_read_scope(RelayDSP *dsp, int slot, float *samples, int count);
float relay_peak(RelayDSP *dsp, int channel);
float relay_activity(RelayDSP *dsp, int slot);
int relay_playhead(RelayDSP *dsp, int slot);

#ifdef __cplusplus
}
#endif
#endif
