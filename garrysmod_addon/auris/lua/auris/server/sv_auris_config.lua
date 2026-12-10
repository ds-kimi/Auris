-- Loads lua/auris/config.lua and merges with ConVar overrides.
-- Must run before sv_auris_boot.lua so Boot() has a valid Auris._config.

local DEFAULTS = {
    -- core
    model            = "data/auris/base_en_acft_q8_0.bin",
    port             = 4000,
    threads          = 1,
    workers          = 0,
    max_queue_seconds = 30,
    vad_model        = "garrysmod/data/auris/ggml-silero-v6.2.0.bin",
    affinity         = true,
    pin_main_thread  = true,
    worker_cores     = "",
    auto_workers     = false,
    backend          = "whisper",
    onnx_model_type  = "moonshine",
    onnx_model_dir   = "garrysmod/data/auris/sherpa-onnx-moonshine-tiny-en-quantized-2026-02-27",
    language         = "en",
    debug            = false,
    print_progress   = false,
    print_timestamps = false,
    single_segment   = true,
    no_context       = true,

    -- sampling
    use_beam_search  = false,
    greedy_best_of   = 2,
    beam_size        = 5,

    -- output
    translate        = false,
    detect_language  = false,
    no_timestamps    = false,
    print_special    = false,
    print_realtime   = false,
    debug_mode       = false,
    tdrz_enable      = false,

    -- token timestamps
    token_timestamps     = false,
    thold_pt             = 0.01,
    thold_ptsum          = 0.01,
    max_len              = 0,
    split_on_word        = false,
    max_tokens           = 0,

    -- filtering
    suppress_blank       = true,
    suppress_nst         = false,
    no_speech_thold      = 0.6,
    suppress_regex       = "",
    initial_prompt       = "",
    carry_initial_prompt = false,
    vad_thold            = 0.6,
    freq_thold           = 100.0,

    -- decoding
    temperature      = 0.0,
    temperature_inc  = 0.2,
    entropy_thold    = 2.4,
    logprob_thold    = -1.0,
    max_initial_ts   = 1.0,
    length_penalty   = -1.0,

    -- context
    n_max_text_ctx = 16384,
    offset_ms      = 0,
    duration_ms    = 0,
    audio_ctx      = 0,
    dynamic_audio_ctx = true,

    -- capture
    preserve_timeline = false,
    capture_only      = false,

    -- remote backend
    openai_api_key = "",
    openai_model   = "whisper-1",
}

---@return table
local function loadFileConfig()
    local ok, result = pcall(include, "auris/config.lua")
    -- If the file is missing or malformed, fall back to defaults silently.
    -- Boot will still succeed; the operator sees normal behaviour.
    if not ok or type(result) ~= "table" then return {} end
    return result
end

---@param cfg table
local function registerConVars(cfg)
    CreateConVar("auris_threads",  tostring(cfg.threads),  FCVAR_ARCHIVE, "Whisper CPU threads per worker")
    CreateConVar("auris_workers",  tostring(cfg.workers),  FCVAR_ARCHIVE, "Transcription workers (0 = auto)")
    CreateConVar("auris_language", tostring(cfg.language), FCVAR_ARCHIVE, "Transcription language code")
    CreateConVar("auris_affinity", cfg.affinity and "1" or "0", FCVAR_ARCHIVE, "Keep workers off the game tick core")
    CreateConVar("auris_backend",  tostring(cfg.backend),  FCVAR_ARCHIVE, "Local engine: whisper or onnx (64-bit only)")
    CreateConVar("auris_capture_only", cfg.capture_only and "1" or "0", FCVAR_ARCHIVE, "Deliver voice audio only, never load a speech model")
    CreateConVar("auris_debug",    cfg.debug and "1" or "0", FCVAR_ARCHIVE, "Enable Auris debug output")
end

-- ConVar wins over file value so server.cfg takes precedence.
---@param cfg table
local function applyConVarOverrides(cfg)
    cfg.threads  = tonumber(GetConVar("auris_threads"):GetInt())  or cfg.threads
    cfg.workers  = tonumber(GetConVar("auris_workers"):GetInt())  or cfg.workers
    cfg.language = GetConVar("auris_language"):GetString()        or cfg.language
    cfg.backend  = GetConVar("auris_backend"):GetString()         or cfg.backend
    cfg.debug    = GetConVar("auris_debug"):GetBool()
    cfg.affinity = GetConVar("auris_affinity"):GetBool()
    cfg.capture_only = GetConVar("auris_capture_only"):GetBool()
end

function Auris.LoadConfig()
    local file = loadFileConfig()
    local cfg  = table.Merge(table.Copy(DEFAULTS), file)
    registerConVars(cfg)
    applyConVarOverrides(cfg)
    Auris._config = cfg
end
