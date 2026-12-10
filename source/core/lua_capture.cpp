// Lua bindings for capture-only mode: audio delivery with no speech model
#include "core/lua_bindings.h"
#include "audio/audio_buffer.h"
#include "audio/voice_key.h"
#include "core/local_model.h"
#include "platform/cpu_features.h"
#include "vad/capture_gate.h"

using namespace GarrysMod::Lua;

// auris.FlushCapture(userid) -> string|nil
// Like FlushRaw, but the clip must pass the same speech gates a worker would
// apply, so capture consumers do not receive key clicks and breathing.
// FlushRaw stays ungated: the OpenAI backend has always sent everything.
LUA_FUNCTION(Whisper_FlushCapture) {
    int userid = VoiceKeyFromLua(LUA->CheckNumber(1));
    auto audio = GetAudioBuffer().Flush(userid);
    if (audio.empty() || !GateCapturedAudio(audio)) {
        LUA->PushNil();
        return 1;
    }
    LUA->PushString(reinterpret_cast<const char*>(audio.data()),
        audio.size() * sizeof(float));
    return 1;
}

// auris.CpuSupported() -> bool
// False = the local backends would refuse to start on this CPU
LUA_FUNCTION(Whisper_CpuSupported) {
    LUA->PushBool(CpuHasRequiredFeatures());
    return 1;
}

// auris.LocalModelPresent(modelPath) -> bool
// Reads the backend choice from the config, so call it after SetConfig
LUA_FUNCTION(Whisper_LocalModelPresent) {
    LUA->PushBool(LocalModelPresent(LUA->CheckString(1)));
    return 1;
}
