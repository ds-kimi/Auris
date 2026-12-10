-- Initialises the auris C++ module.
-- Sets Auris._ready = true only on full success so the poll loop
-- and submodules have a reliable gate to check before acting.

-- .en.bin models hard-code English; passing a different language to them
-- causes auris to silently produce garbage output.
---@param cfg table
---@return string
local function resolveLanguage(cfg)
    if string.find(cfg.model, "%.en%.bin$") then return "en" end
    return cfg.language
end

local clampNumber = Auris._sanitize.clampNumber
local resolveVadModel = Auris._sanitize.resolveVadModel
local resolveChoice = Auris._sanitize.resolveChoice
local resolveModelDir = Auris._sanitize.resolveModelDir
local resolveCpuList = Auris._sanitize.resolveCpuList

local BACKENDS = { whisper = true, onnx = true }
-- J1 wires Moonshine only; the module rejects the others with a clear error
local ONNX_MODEL_TYPES = { moonshine = true, parakeet = true, zipformer = true, sensevoice = true }
local DEFAULT_ONNX_DIR = "garrysmod/data/auris/sherpa-onnx-moonshine-tiny-en-quantized-2026-02-27"

---@param cfg table
---@return table
local function buildWhisperConfig(cfg)
    return {
        -- core
        language         = resolveLanguage(cfg),
        n_threads        = math.floor(clampNumber(cfg.threads, 1, 8, 1)),
        workers          = math.floor(clampNumber(cfg.workers, 0, 8, 0)),
        max_queue_seconds = clampNumber(cfg.max_queue_seconds, 1, 600, 30),
        vad_model        = resolveVadModel(cfg.vad_model),
        affinity         = cfg.affinity ~= false,
        pin_main_thread  = cfg.pin_main_thread ~= false,
        worker_cores     = resolveCpuList(cfg.worker_cores),
        auto_workers     = cfg.auto_workers == true,
        backend          = resolveChoice(cfg.backend, BACKENDS, "whisper"),
        onnx_model_type  = resolveChoice(cfg.onnx_model_type, ONNX_MODEL_TYPES, "moonshine"),
        onnx_model_dir   = resolveModelDir(cfg.onnx_model_dir, DEFAULT_ONNX_DIR),
        print_progress   = cfg.print_progress,
        print_timestamps = cfg.print_timestamps,
        single_segment   = cfg.single_segment,
        no_context       = cfg.no_context,

        -- sampling
        use_beam_search  = cfg.use_beam_search,
        greedy_best_of   = cfg.greedy_best_of,
        beam_size        = cfg.beam_size,

        -- output
        translate             = cfg.translate,
        detect_language       = cfg.detect_language,
        no_timestamps         = cfg.no_timestamps,
        print_special         = cfg.print_special,
        print_realtime        = cfg.print_realtime,
        debug_mode            = cfg.debug_mode,
        tdrz_enable           = cfg.tdrz_enable,

        -- token timestamps
        token_timestamps     = cfg.token_timestamps,
        thold_pt             = cfg.thold_pt,
        thold_ptsum          = cfg.thold_ptsum,
        max_len              = cfg.max_len,
        split_on_word        = cfg.split_on_word,
        max_tokens           = cfg.max_tokens,

        -- filtering
        suppress_blank       = cfg.suppress_blank,
        suppress_nst         = cfg.suppress_nst,
        no_speech_thold      = cfg.no_speech_thold,
        suppress_regex       = cfg.suppress_regex,
        initial_prompt       = cfg.initial_prompt,
        carry_initial_prompt = cfg.carry_initial_prompt,
        vad_thold            = cfg.vad_thold,
        freq_thold           = cfg.freq_thold,

        -- decoding
        temperature      = cfg.temperature,
        temperature_inc  = cfg.temperature_inc,
        entropy_thold    = cfg.entropy_thold,
        logprob_thold    = cfg.logprob_thold,
        max_initial_ts   = cfg.max_initial_ts,
        length_penalty   = cfg.length_penalty,

        -- context
        n_max_text_ctx = cfg.n_max_text_ctx,
        offset_ms      = cfg.offset_ms,
        duration_ms    = cfg.duration_ms,
        audio_ctx      = cfg.audio_ctx,
        dynamic_audio_ctx = cfg.dynamic_audio_ctx == true,
    }
end

-- _G survives lua_refresh (the Auris table does not): the C++ module keeps
-- the pipeline it was started with, so the mode is not re-resolved when a
-- model file appears later. A map change or restart picks it up.
---@param cfg table
---@return boolean ok false when the module could not start
local function startModule(cfg)
    if _G.__AurisInitDone then return true end
    local mode, reason = Auris.ResolveMode(cfg)
    -- remote and capture both skip whisper/ONNX: only the voice decoder starts
    if not auris.Init(cfg.model, mode ~= "local") then
        ErrorNoHalt("[Auris] Failed to init (model: " .. tostring(cfg.model) .. ")\n")
        return false
    end
    if mode == "capture" then
        MsgC(Color(255, 200, 80), "[Auris] Running capture-only (" .. reason .. "): voice audio goes to Auris_Voice, nothing is transcribed\n")
    end
    _G.__AurisInitDone, _G.__AurisMode = true, mode
    return true
end

function Auris.Boot()
    local cfg = Auris._config
    -- SetConfig first: the worker pool is sized from it at Init, and the mode
    -- probe and capture gate read backend and VAD settings from it. Remote
    -- mode never sent it, so it still does not.
    if cfg.openai_api_key == "" or cfg.capture_only == true then
        auris.SetConfig(buildWhisperConfig(cfg))
    end
    if not startModule(cfg) then return end

    -- Capture fidelity changes what lands in the buffer, so it applies to every
    -- mode. Guarded so an older module binary still boots.
    if isfunction(auris.SetPreserveTimeline) then
        auris.SetPreserveTimeline(cfg.preserve_timeline == true)
    end

    auris.Debug(cfg.debug)
    -- __AurisMode is missing only after a hot refresh from a pre-capture Lua
    Auris._mode = _G.__AurisMode or (cfg.openai_api_key ~= "" and "remote" or "local")
    Auris._ready = true
    print("[Auris] v" .. (auris.VERSION or "?") .. " ready (" .. Auris._mode .. ")")
end
