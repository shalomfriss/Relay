#include "RelayDSP.h"

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <memory>
#include <numbers>
#include <vector>

namespace {
using std::clamp;

constexpr auto pi = std::numbers::pi_v<float>;
constexpr auto tau = 2 * pi;
constexpr auto dirty = 4;

struct Wire {
    int slot = -1;
    int port = 0;
    bool delayed = false;
};

struct Module {
    bool active = false;
    RelayKind kind = RelayOsc;
    uint64_t identity = 0;
    int smoothMask = 0;
    std::array<float, RelayParameterLimit> parameters{};
    std::array<Wire, RelayPortLimit> inputs{};
    std::array<int, RelayStepCount> notes{};
    std::array<bool, RelayStepCount> gates{};
    std::array<uint16_t, 3> drumHits{};
    std::array<uint16_t, 3> drumAccents{};
};

struct Graph {
    std::array<Module, RelayModuleLimit> modules{};
    std::array<int, RelayModuleLimit> order{};
    int count = 0;

    void compile() {
        std::array<int, RelayModuleLimit> visited;
        visited.fill(-1);
        count = 0;

        while (true) {
            int ready = -1;
            int firstPending = -1;
            for (int slot = 0; slot < RelayModuleLimit; ++slot) {
                const auto &module = modules[slot];
                if (!module.active || visited[slot] >= 0) continue;
                if (firstPending < 0) firstPending = slot;
                const auto pending = [&](const Wire &wire) {
                    return wire.slot >= 0 && visited[wire.slot] < 0;
                };
                if (std::none_of(module.inputs.begin(), module.inputs.end(), pending)) {
                    ready = slot;
                    break;
                }
            }
            // Each back edge in a feedback loop uses the previous sample.
            if (ready < 0) ready = firstPending;
            if (ready < 0) break;
            visited[ready] = count;
            order[count++] = ready;
        }

        for (int index = 0; index < count; ++index) {
            for (auto &wire : modules[order[index]].inputs) {
                wire.delayed = wire.slot >= 0 && visited[wire.slot] >= index;
            }
        }
    }
};

struct Telemetry {
    std::atomic<float> activity{0};
    std::atomic<int> step{-1};
    std::array<std::atomic<float>, RelayScopeCount> scope{};
    std::atomic<int> cursor{0};
};

struct DrumState {
    std::array<float, 3> ages{};
    std::array<float, 3> levels{};
    float kickPhase = 0;
    float snarePhase = 0;
    float hatPhase = 0;
    float filteredNoise = 0;
    float previousNoise = 0;
};

struct State {
    uint64_t identity = 0;
    std::array<float, RelayParameterLimit> parameters{};
    std::array<float, RelayPortLimit> output{};
    std::array<float, RelayPortLimit> previous{};
    float phase = 0;
    double clockPhase = 0;
    float memory1 = 0;
    float memory2 = 0;
    float held = 0;
    float envelope = 0;
    float releaseScale = 0;
    float pulse = 0;
    float scopeAverage = 0;
    bool lastGate = false;
    bool initialized = false;
    int stage = 0;
    int tick = -1;
    int written = 0;
    int cursor = 0;
    int scopeCursor = 0;
    int scopeCounter = 0;
    uint32_t random = 1;
    std::vector<float> ring;
    DrumState drums{};

    void reset(const Module &module) {
        identity = module.identity;
        parameters = module.parameters;
        output.fill(0);
        previous.fill(0);
        phase = memory1 = memory2 = held = envelope = releaseScale = pulse = scopeAverage = 0;
        clockPhase = 0;
        lastGate = initialized = false;
        stage = written = cursor = scopeCursor = scopeCounter = 0;
        tick = -1;
        random = static_cast<uint32_t>(identity * 2654435761u) | 1u;
        drums = {};
    }

    float noise() {
        random ^= random << 13;
        random ^= random >> 17;
        random ^= random << 5;
        return static_cast<float>(random >> 8) / 8388608.f - 1.f;
    }

    float tap(int delay, int channel) const {
        if (delay <= 0 || delay > written) return 0;
        int index = cursor - delay;
        if (index < 0) index += static_cast<int>(ring.size() / 2);
        return ring[2 * index + channel];
    }

    void write(float left, float right) {
        const int capacity = static_cast<int>(ring.size() / 2);
        ring[2 * cursor] = left;
        ring[2 * cursor + 1] = right;
        if (++cursor == capacity) cursor = 0;
        written = std::min(written + 1, capacity);
    }
};

float advance(float phase, float increment) {
    const float next = phase + increment;
    return next >= 1 ? next - 1 : next;
}

float polyBLEP(float phase, float increment) {
    if (phase < increment) {
        const float t = phase / increment;
        return t + t - t * t - 1;
    }
    if (phase > 1 - increment) {
        const float t = (phase - 1) / increment;
        return t * t + t + t + 1;
    }
    return 0;
}

float wave(int shape, float phase, float increment, float width) {
    switch (shape) {
        case 1: return 1 - 4 * std::abs(phase - 0.5f);
        case 2: return 2 * phase - 1 - polyBLEP(phase, increment);
        case 3: {
            const float edge = advance(phase, 1 - width);
            return (phase < width ? 1.f : -1.f) + polyBLEP(phase, increment) - polyBLEP(edge, increment);
        }
        default: return std::sin(tau * phase);
    }
}

float limit(float signal) {
    return signal / std::sqrt(1 + signal * signal);
}

float quantize(float input, int scale) {
    constexpr std::array masks{0xFFF, 0xAB5, 0x5AD, 0x295};
    const float pitch = clamp(input, -8.f, 8.f) * 12;
    const int center = static_cast<int>(std::lround(pitch));
    const int mask = masks[clamp(scale, 0, 3)];
    int nearest = center;
    float error = 13;
    for (int offset = -3; offset <= 3; ++offset) {
        const int note = center + offset;
        const int pitchClass = ((note % 12) + 12) % 12;
        const float distance = std::abs(pitch - static_cast<float>(note));
        if ((mask & (1 << pitchClass)) && distance < error) {
            nearest = note;
            error = distance;
        }
    }
    return static_cast<float>(nearest) / 12;
}
} // namespace

struct RelayDSP {
    explicit RelayDSP(double sampleRate)
        : rate(static_cast<float>(sampleRate)),
          smooth(1 - std::exp(-1 / (rate * 0.006f))) {
        for (auto &state : states) {
            state.ring.resize(static_cast<size_t>(rate * 1.25f + 4) * 2);
        }
    }

    const float rate;
    const float smooth;
    std::array<Graph, 3> graphs{};
    std::array<State, RelayModuleLimit> states{};
    std::array<Telemetry, RelayModuleLimit> telemetry{};
    std::array<std::atomic<float>, 2> peaks{};
    std::atomic<int> middle{1};
    int front = 0;  // consumer only
    int back = 2;   // producer only
    std::atomic<int> playing{0};
    std::atomic<float> bpm{110};
    std::atomic<int> note{60 << 8};
    std::array<int, RelayModuleLimit> delayedSources{};
    int delayedCount = 0;

    void acquireGraph() {
        if (!(middle.load(std::memory_order_acquire) & dirty)) return;
        front = middle.exchange(front, std::memory_order_acq_rel) & 3;
        const auto &graph = graphs[front];
        std::array<bool, RelayModuleLimit> needsPrevious{};
        for (int index = 0; index < graph.count; ++index) {
            const int slot = graph.order[index];
            const auto &module = graph.modules[slot];
            auto &state = states[slot];
            if (state.identity != module.identity) {
                state.reset(module);
                auto &meter = telemetry[slot];
                meter.step.store(-1, std::memory_order_relaxed);
                meter.cursor.store(0, std::memory_order_relaxed);
                for (auto &sample : meter.scope) sample.store(0, std::memory_order_relaxed);
            }
            for (const auto &wire : module.inputs) {
                if (wire.delayed) needsPrevious[wire.slot] = true;
            }
        }
        delayedCount = 0;
        for (int slot = 0; slot < RelayModuleLimit; ++slot) {
            if (needsPrevious[slot]) delayedSources[delayedCount++] = slot;
        }
    }

    float read(const Module &module, int port, float fallback = 0) const {
        const auto &wire = module.inputs[port];
        if (wire.slot < 0) return fallback;
        const auto &source = states[wire.slot];
        return wire.delayed ? source.previous[wire.port] : source.output[wire.port];
    }

    void renderDrums(State &state, const Module &module, bool clock, bool reset) const {
        auto &drums = state.drums;
        const auto &p = state.parameters;
        auto &out = state.output;
        if (reset) state.tick = -1;
        if (clock && (!state.lastGate || state.tick < 0)) {
            state.tick = (state.tick + 1) % RelayDrumSteps;
            const uint16_t step = 1u << state.tick;
            for (int lane = 0; lane < 3; ++lane) {
                if ((module.drumHits[lane] & step) == 0) continue;
                drums.ages[lane] = 0;
                drums.levels[lane] = (module.drumAccents[lane] & step) ? 1.f : 0.71f;
                if (lane == 0) drums.kickPhase = 0;
                if (lane == 1) drums.snarePhase = 0;
            }
        }
        state.lastGate = clock;

        const float kickAge = drums.ages[0];
        const float kickEnv = std::exp(-3.7f * kickAge / p[1]) * std::min(kickAge * 1650, 1.f);
        const float kickPunch = std::exp(-kickAge * 56);
        const float kick = (std::sin(tau * drums.kickPhase) * 1.30f +
                            std::sin(tau * drums.kickPhase * 2) * kickPunch * 0.13f) * kickEnv;
        drums.kickPhase = advance(drums.kickPhase, p[0] * (1 + 2.4f * kickPunch) / rate);

        const float white = state.noise();
        drums.filteredNoise += (0.12f + 0.28f * p[2]) * (white - drums.filteredNoise);
        const float colored = std::lerp(drums.filteredNoise, white, p[2] * 0.65f);
        const float snareAge = drums.ages[1];
        const float snareAttack = std::min(snareAge * 3300, 1.f);
        const float skin = std::sin(tau * drums.snarePhase) * 0.45f +
                           std::sin(tau * drums.snarePhase * 2) * 0.12f;
        const float snare = snareAttack * (skin * std::exp(-snareAge * 43) +
            colored * 1.8f * std::exp(-snareAge * (19 - p[2] * 7)));

        const float hatAge = drums.ages[2];
        const float metal = std::sin(tau * drums.hatPhase) * 0.13f;
        const float hatLength = p[3] * (drums.levels[2] > 0.9f ? 2.f : 1.f);
        const float hat = ((white - drums.previousNoise) * 0.4f + metal) *
            std::exp(-3.65f * hatAge / hatLength) * std::min(hatAge * 4600, 1.f);
        drums.previousNoise = white;
        drums.snarePhase = advance(drums.snarePhase, (182 + p[2] * 38) / rate);
        drums.hatPhase = advance(drums.hatPhase, 7123 / rate);

        out[0] = kick * drums.levels[0] * 0.90f;
        out[1] = snare * drums.levels[1] * 0.63f;
        out[2] = hat * drums.levels[2] * 0.56f;
        out[3] = limit((out[0] + out[1] + out[2]) * 1.22f);
        for (auto &age : drums.ages) age = std::min(age + 1 / rate, 2.f);
    }

    void renderString(State &state, float pitch, bool gate) const {
        const auto &p = state.parameters;
        const float frequency = 261.625565f * std::exp2(clamp(pitch + p[0] + p[1] / 12, -5.f, 4.f));
        const float period = rate / frequency - 0.35f;
        const int taps = static_cast<int>(period);
        const float fraction = period - static_cast<float>(taps);
        if (gate && !state.lastGate) {
            state.written = 0;
            state.cursor = 0;
            state.envelope = 1;
            state.held = 0;
            state.stage = taps + 2;
        }
        state.lastGate = gate;
        if (state.envelope < 0.00006f && state.stage == 0) {
            state.output[0] = 0;
            return;
        }

        const float current = std::lerp(state.tap(taps, 0), state.tap(taps + 1, 0), fraction);
        const float damping = 0.17f + p[3] * 0.63f;
        state.held += damping * (current - state.held);
        float drive = state.held * clamp(1 - 5.2f / (p[2] * frequency), 0.05f, 0.998f);
        if (state.stage > 0) {
            drive += state.noise() * (0.36f + p[3] * 0.45f);
            --state.stage;
        }
        state.write(drive, 0);
        state.envelope *= 1 - 4.0f / (p[2] * rate);
        state.output[0] = drive * state.envelope;
    }

    void process(int slot, const Module &module, bool running, float tempo, int key,
                 float &left, float &right) {
        auto &state = states[slot];
        auto &p = state.parameters;
        auto &out = state.output;
        for (int index = 0; index < RelayParameterLimit; ++index) {
            const float target = module.parameters[index];
            if (module.smoothMask & (1 << index)) {
                p[index] += smooth * (target - p[index]);
            } else {
                p[index] = target;
            }
        }
        const float a = read(module, 0);
        const float b = read(module, 1);
        const float c = read(module, 2);
        const float d = read(module, 3);

        switch (module.kind) {
            case RelayOsc: {
                const float pitch = clamp(p[0] + p[1] / 12 + a + b * p[3], -9.f, 7.f);
                const float frequency = 261.625565f * std::exp2(pitch);
                const float increment = clamp(frequency / rate, 0.000001f, 0.45f);
                const bool sync = d > 0.5f;
                if (sync && !state.lastGate) state.phase = 0;
                state.lastGate = sync;
                const float width = clamp(p[2] + c * 0.42f, 0.05f, 0.95f);
                out[0] = wave(0, state.phase, increment, width);
                out[1] = wave(1, state.phase, increment, width);
                out[2] = wave(2, state.phase, increment, width);
                out[3] = wave(3, state.phase, increment, width);
                state.phase = advance(state.phase, increment);
                break;
            }
            case RelayNoise: {
                const float white = state.noise();
                state.memory1 = 0.92f * state.memory1 + 0.08f * white;
                state.memory2 = 0.985f * state.memory2 + 0.015f * white;
                out[0] = white * p[0];
                out[1] = clamp((state.memory1 * 1.6f + state.memory2 * 2.5f) * p[0], -1.f, 1.f);
                break;
            }
            case RelayFilter: {
                const float cutoff = clamp(p[0] * std::exp2(clamp(b * p[2] * 5, -8.f, 8.f)),
                                           20.f, rate * 0.42f);
                const float g = std::tan(pi * cutoff / rate);
                const float k = 2.f - 1.92f * clamp(p[1] + c * 0.7f, 0.f, 1.f);
                const float input = limit(a * (1 + p[3] * 4));
                const float v1 = (state.memory1 + g * (input - state.memory2)) / (1 + g * (g + k));
                const float v2 = state.memory2 + g * v1;
                state.memory1 = 2 * v1 - state.memory1;
                state.memory2 = 2 * v2 - state.memory2;
                out[0] = v2;
                out[1] = v1;
                out[2] = input - k * v1 - v2;
                out[3] = input - k * v1;
                break;
            }
            case RelayVCA: {
                const float control = clamp(p[0] + b * p[1], 0.f, 1.f);
                const float gain = p[2] > 0.5f ? control * control : control;
                state.memory1 += smooth * (gain - state.memory1);
                out[0] = a * state.memory1;
                break;
            }
            case RelayADSR: {
                const bool gate = a > 0.5f;
                const bool trigger = b > 0.5f;
                if ((gate && state.stage == 0) || (gate && state.stage == 4) ||
                    (trigger && !state.lastGate)) {
                    state.stage = 1;
                } else if (!gate && state.stage > 0 && state.stage < 4 && !trigger) {
                    state.stage = 4;
                    state.releaseScale = state.envelope;
                }
                state.lastGate = trigger;
                switch (state.stage) {
                    case 1:
                        state.envelope += 1 / (p[0] * rate);
                        if (state.envelope >= 1) {
                            state.envelope = 1;
                            state.stage = 2;
                        }
                        break;
                    case 2:
                        state.envelope -= (1 - p[2]) / (p[1] * rate);
                        if (state.envelope <= p[2]) state.stage = 3;
                        break;
                    case 3: state.envelope = p[2]; break;
                    case 4:
                        state.envelope -= state.releaseScale / (p[3] * rate);
                        if (state.envelope <= 0) {
                            state.envelope = 0;
                            state.stage = 0;
                        }
                        break;
                    default: break;
                }
                out[0] = state.envelope;
                out[1] = -state.envelope;
                break;
            }
            case RelayLFO: {
                const bool reset = b > 0.5f;
                if (reset && !state.lastGate) state.phase = 0;
                state.lastGate = reset;
                const float increment = clamp(p[0] * std::exp2(clamp(a * 3, -8.f, 8.f)) / rate,
                                              0.0000001f, 0.20f);
                for (int shape = 0; shape < 4; ++shape) {
                    const float signal = wave(shape, state.phase, increment, 0.5f);
                    out[shape] = (p[2] > 0.5f ? signal * 0.5f + 0.5f : signal) * p[1];
                }
                state.phase = advance(state.phase, increment);
                break;
            }
            case RelayClock: {
                if (!running) {
                    state.clockPhase = 0;
                    state.initialized = false;
                    out[0] = out[1] = 0;
                    out[2] = out[3] = 0;
                    break;
                }
                const double increment = tempo / (60.0 * rate);
                out[0] = state.clockPhase < p[0] ? 1.f : 0.f;
                out[1] = std::fmod(state.clockPhase * 4, 1.0) < p[0] ? 1.f : 0.f;
                out[2] = !state.initialized ? 1.f : 0.f;
                out[3] = std::fmod(state.clockPhase * 2, 1.0) < p[0] ? 1.f : 0.f;
                state.initialized = true;
                state.clockPhase += increment;
                if (state.clockPhase >= 1) state.clockPhase -= 1;
                break;
            }
            case RelaySequencer: {
                const bool clock = a > 0.5f;
                if (b > 0.5f) state.tick = -1;
                const int length = clamp(static_cast<int>(p[0]), 1, static_cast<int>(RelayStepCount));
                if (clock && (!state.lastGate || state.tick < 0)) state.tick = (state.tick + 1) % length;
                state.lastGate = clock;
                const int index = clamp(state.tick, 0, length - 1);
                out[0] = static_cast<float>(module.notes[index] + static_cast<int>(p[1])) / 12;
                out[1] = clock && module.gates[index] ? 1.f : 0.f;
                break;
            }
            case RelayMixer:
                out[0] = (a * p[0] + b * p[1] + c * p[2] + d * p[3]) * 0.7f;
                break;
            case RelayAttenuverter:
                out[0] = a * p[0] + p[1];
                break;
            case RelayMultiple:
                out[0] = out[1] = out[2] = a;
                break;
            case RelayHold: {
                const bool gate = b > 0.5f;
                if (gate && !state.lastGate) state.held = read(module, 0, state.noise());
                state.lastGate = gate;
                out[0] = state.held;
                break;
            }
            case RelayQuantizer: {
                if (a != state.memory1 || p[0] != state.memory2 || !state.initialized) {
                    state.held = quantize(a, static_cast<int>(p[0]));
                    state.memory1 = a;
                    state.memory2 = p[0];
                    state.initialized = true;
                }
                out[0] = state.held;
                break;
            }
            case RelaySlew:
                if (!state.initialized) {
                    state.held = a;
                    state.initialized = true;
                }
                state.held += (a - state.held) / (rate * (a > state.held ? p[0] : p[1]) + 1);
                out[0] = state.held;
                break;
            case RelayRing:
                out[0] = a * b * p[0] + a * (1 - p[0]);
                break;
            case RelayDelay: {
                const float delay = clamp(p[0] * rate, 1.f, rate * 1.18f);
                const int offset = static_cast<int>(delay);
                const float fraction = delay - static_cast<float>(offset);
                const float dryR = read(module, 1, a);
                const float echoL = std::lerp(state.tap(offset, 0), state.tap(offset + 1, 0), fraction);
                const float echoR = std::lerp(state.tap(offset, 1), state.tap(offset + 1, 1), fraction);
                const bool pingPong = p[3] > 0.5f;
                const float feedR = pingPong ? b : dryR;
                state.write(limit(a + (pingPong ? echoR : echoL) * p[1]),
                            limit(feedR + (pingPong ? echoL : echoR) * p[1]));
                out[0] = a * (1 - p[2]) + echoL * p[2];
                out[1] = dryR * (1 - p[2]) + echoR * p[2];
                break;
            }
            case RelayReverb: {
                const float dryR = read(module, 1, a);
                const float scale = 0.7f + p[0] * 0.9f;
                const float t = rate * scale;
                const float reflectionsL = state.tap(static_cast<int>(t * 0.0297f), 0) * 0.50f +
                    state.tap(static_cast<int>(t * 0.0411f), 1) * 0.34f -
                    state.tap(static_cast<int>(t * 0.0631f), 0) * 0.28f;
                const float reflectionsR = state.tap(static_cast<int>(t * 0.0329f), 1) * 0.50f +
                    state.tap(static_cast<int>(t * 0.0473f), 0) * 0.34f -
                    state.tap(static_cast<int>(t * 0.0719f), 1) * 0.28f;
                const float damping = 0.8f - p[1] * 0.76f;
                state.memory1 += damping * (reflectionsL - state.memory1);
                state.memory2 += damping * (reflectionsR - state.memory2);
                state.write(limit(a + state.memory1 * (0.4f + p[0] * 0.49f)),
                            limit(dryR + state.memory2 * (0.4f + p[0] * 0.49f)));
                out[0] = a * (1 - p[2]) + reflectionsL * p[2];
                out[1] = dryR * (1 - p[2]) + reflectionsR * p[2];
                break;
            }
            case RelayDrive: {
                const float pushed = a * p[0];
                const float wet = p[2] > 0.5f
                    ? 1 - 4 * std::abs((pushed * 0.25f + 0.25f) -
                          std::floor(pushed * 0.25f + 0.25f) - 0.5f)
                    : limit(pushed);
                out[0] = a * (1 - p[1]) + wet * p[1];
                break;
            }
            case RelayOutput: {
                const float pan = clamp(p[1] + c, -1.f, 1.f);
                left += a * p[0] * std::sqrt(0.5f * (1 - pan));
                right += read(module, 1, a) * p[0] * std::sqrt(0.5f * (1 + pan));
                break;
            }
            case RelayScope: {
                state.scopeAverage += a;
                const int stride = std::max(1, static_cast<int>(p[0] * rate / static_cast<float>(RelayScopeCount)));
                if (++state.scopeCounter >= stride) {
                    const float sample = state.scopeAverage / static_cast<float>(state.scopeCounter);
                    telemetry[slot].scope[state.scopeCursor].store(sample, std::memory_order_relaxed);
                    state.scopeCursor = (state.scopeCursor + 1) % RelayScopeCount;
                    state.scopeCounter = 0;
                    state.scopeAverage = 0;
                }
                out[0] = a;
                break;
            }
            case RelayKeyboard:
                out[0] = static_cast<float>((key >> 8) - 60 + static_cast<int>(p[0])) / 12;
                out[1] = (key & 127) != 0 ? 1.f : 0.f;
                out[2] = static_cast<float>(key & 127) / 127;
                break;
            case RelayDivider: {
                const bool clock = a > 0.5f;
                if (b > 0.5f && state.pulse == 0) state.tick = -1;
                state.pulse = b > 0.5f ? 1.f : 0.f;
                if (clock && !state.lastGate) state.tick = (state.tick + 1) % 8;
                state.lastGate = clock;
                for (int port = 0; port < 3; ++port) {
                    out[port] = clock && state.tick >= 0 && state.tick % (2 << port) == 0 ? 1.f : 0.f;
                }
                break;
            }
            case RelayLogic: {
                const bool highA = a > 0.5f;
                const bool highB = b > 0.5f;
                out[0] = highA && highB;
                out[1] = highA || highB;
                out[2] = highA != highB;
                out[3] = !highA;
                break;
            }
            case RelayComparator: {
                const float difference = a - p[0] - b;
                if (difference > p[1] * 0.5f) state.lastGate = true;
                if (difference < -p[1] * 0.5f) state.lastGate = false;
                out[0] = state.lastGate;
                out[1] = !state.lastGate;
                break;
            }
            case RelayDrums:
                renderDrums(state, module, a > 0.5f, b > 0.5f);
                break;
            case RelayString:
                renderString(state, a, b > 0.5f);
                break;
            case RelayFollower: {
                const float rectified = std::min(std::abs(a), 1.f);
                const float time = rectified > state.held ? p[0] : p[1];
                state.held += (rectified - state.held) / (rate * time + 1);
                out[0] = state.held;
                break;
            }
        }
        // A patched feedback loop can amplify without bound. Keep rack voltages finite.
        for (auto &voltage : out) {
            voltage = std::isfinite(voltage) ? clamp(voltage, -24.f, 24.f) : 0;
        }
    }
};

extern "C" {
RelayDSP *relay_create(double sampleRate) {
    return new RelayDSP(sampleRate);
}

void relay_destroy(RelayDSP *dsp) { delete dsp; }
void relay_begin(RelayDSP *dsp) { dsp->graphs[dsp->back] = {}; }

void relay_module(RelayDSP *dsp, int slot, RelayKind kind, uint64_t identity, int smoothMask) {
    auto &module = dsp->graphs[dsp->back].modules[slot];
    module.active = true;
    module.kind = kind;
    module.identity = identity;
    module.smoothMask = smoothMask;
}

void relay_parameter(RelayDSP *dsp, int slot, int parameter, float value) {
    dsp->graphs[dsp->back].modules[slot].parameters[parameter] = value;
}

void relay_route(RelayDSP *dsp, int slot, int input, int sourceSlot, int output) {
    dsp->graphs[dsp->back].modules[slot].inputs[input] = {sourceSlot, output};
}

void relay_step(RelayDSP *dsp, int slot, int step, int semitones, int enabled) {
    auto &module = dsp->graphs[dsp->back].modules[slot];
    module.notes[step] = semitones;
    module.gates[step] = enabled != 0;
}

void relay_pattern(RelayDSP *dsp, int slot, int lane, uint16_t hits, uint16_t accents) {
    auto &module = dsp->graphs[dsp->back].modules[slot];
    module.drumHits[lane] = hits;
    module.drumAccents[lane] = accents;
}

void relay_publish(RelayDSP *dsp) {
    dsp->graphs[dsp->back].compile();
    dsp->back = dsp->middle.exchange(dsp->back | dirty, std::memory_order_acq_rel) & 3;
}

void relay_transport(RelayDSP *dsp, int running, float bpm) {
    dsp->bpm.store(bpm, std::memory_order_relaxed);
    dsp->playing.store(running, std::memory_order_release);
}

void relay_note(RelayDSP *dsp, int note, int velocity) {
    dsp->note.store((note << 8) | velocity, std::memory_order_relaxed);
}

void relay_render(RelayDSP *dsp, float *left, float *right, uint32_t frames) {
    dsp->acquireGraph();
    const auto &graph = dsp->graphs[dsp->front];
    const bool running = dsp->playing.load(std::memory_order_acquire) != 0;
    const float tempo = dsp->bpm.load(std::memory_order_relaxed);
    const int key = dsp->note.load(std::memory_order_relaxed);
    float peakL = 0;
    float peakR = 0;

    for (uint32_t frame = 0; frame < frames; ++frame) {
        for (int index = 0; index < dsp->delayedCount; ++index) {
            auto &state = dsp->states[dsp->delayedSources[index]];
            state.previous = state.output;
        }

        float l = 0;
        float r = 0;
        for (int index = 0; index < graph.count; ++index) {
            const int slot = graph.order[index];
            dsp->process(slot, graph.modules[slot], running, tempo, key, l, r);
        }
        l = limit(l);
        r = limit(r);
        left[frame] = l;
        right[frame] = r;
        peakL = std::max(peakL, std::abs(l));
        peakR = std::max(peakR, std::abs(r));
    }

    const float fall = std::exp(-static_cast<float>(frames) / (dsp->rate * 0.23f));
    dsp->peaks[0].store(std::max(peakL, dsp->peaks[0].load(std::memory_order_relaxed) * fall),
                        std::memory_order_relaxed);
    dsp->peaks[1].store(std::max(peakR, dsp->peaks[1].load(std::memory_order_relaxed) * fall),
                        std::memory_order_relaxed);
    for (int index = 0; index < graph.count; ++index) {
        const int slot = graph.order[index];
        const auto &state = dsp->states[slot];
        auto &telemetry = dsp->telemetry[slot];
        const RelayKind kind = graph.modules[slot].kind;
        const int signal = kind == RelaySequencer || kind == RelayKeyboard ? 1 : 0;
        telemetry.activity.store(std::abs(state.output[signal]), std::memory_order_relaxed);
        if (kind == RelaySequencer || kind == RelayDrums) {
            telemetry.step.store(state.tick, std::memory_order_relaxed);
        } else if (kind == RelayScope) {
            telemetry.cursor.store(state.scopeCursor, std::memory_order_release);
        }
    }
}

void relay_read_scope(RelayDSP *dsp, int slot, float *samples, int count) {
    const auto &telemetry = dsp->telemetry[slot];
    const int cursor = telemetry.cursor.load(std::memory_order_acquire);
    for (int index = 0; index < count; ++index) {
        samples[index] = telemetry.scope[(cursor + index) % RelayScopeCount].load(std::memory_order_relaxed);
    }
}

float relay_peak(RelayDSP *dsp, int channel) {
    return dsp->peaks[channel].load(std::memory_order_relaxed);
}
float relay_activity(RelayDSP *dsp, int slot) {
    return dsp->telemetry[slot].activity.load(std::memory_order_relaxed);
}
int relay_playhead(RelayDSP *dsp, int slot) {
    return dsp->telemetry[slot].step.load(std::memory_order_relaxed);
}
} // extern "C"
