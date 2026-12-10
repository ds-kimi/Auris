// Capture-only mode has no worker slots, so the Silero context lives here and
// is only ever touched from the Lua main thread (auris.FlushCapture).
#include "vad/capture_gate.h"
#include "core/auris_config.h"
#include "vad/silero_gate.h"
#include "vad/vad.h"

static whisper_vad_context* g_vad = nullptr;
// Set once the model was looked for: a missing file is logged once, not per clip
static bool g_vadLookedUp = false;

static whisper_vad_context* CaptureVad(const WhisperConfig& cfg) {
    if (g_vadLookedUp) return g_vad;
    g_vadLookedUp = true;
    if (SileroModelAvailable(cfg.vad_model)) g_vad = InitSileroGate(cfg.vad_model);
    return g_vad;
}

bool GateCapturedAudio(const std::vector<float>& audio) {
    WhisperConfig cfg = GetWhisperConfig();
    // vad_simple and the Silero crop both work in place, the caller keeps the original
    std::vector<float> scratch = audio;
    if (cfg.vad_thold > 0.0f
        && !auris::vad_simple(scratch, 16000, 1000, cfg.vad_thold, cfg.freq_thold, false)) {
        return false;
    }
    whisper_vad_context* vad = CaptureVad(cfg);
    if (!vad) return true;
    scratch = audio;
    return SileroCropToSpeech(vad, scratch);
}

void ShutdownCaptureGate() {
    if (g_vad) whisper_vad_free(g_vad);
    g_vad = nullptr;
    g_vadLookedUp = false;
}
