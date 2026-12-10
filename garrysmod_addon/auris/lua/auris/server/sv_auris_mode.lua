-- Picks the pipeline Auris runs: "local" (whisper/ONNX), "remote" (OpenAI) or
-- "capture" (voice audio only, no speech model). Decided once per boot because
-- the C++ side either starts a worker pool at Init or never does.

-- Probes that only exist in module binaries with capture support
---@return boolean
local function moduleSupportsCapture()
    return isfunction(auris.FlushCapture)
        and isfunction(auris.CpuSupported)
        and isfunction(auris.LocalModelPresent)
end

-- Reports the path Init would actually open, so the console line is actionable
---@param cfg table
---@return string|nil reason nil when the local backend can start
local function localBlocker(cfg)
    if not auris.CpuSupported() then
        return "this CPU lacks AVX2/FMA/F16C, which the local backends need"
    end
    if auris.LocalModelPresent(cfg.model) then return nil end
    local path = cfg.backend == "onnx" and cfg.onnx_model_dir or cfg.model
    return "no " .. tostring(cfg.backend) .. " model found at " .. tostring(path)
end

-- Must run after auris.SetConfig: LocalModelPresent reads the backend choice from it.
---@param cfg table
---@return string mode "local" | "remote" | "capture"
---@return string|nil reason why capture mode was chosen
function Auris.ResolveMode(cfg)
    local capable = moduleSupportsCapture()
    if cfg.capture_only == true then
        if capable then return "capture", "capture_only is set" end
        -- An old binary cannot gate or hand out audio without a backend;
        -- booting as before is safer than a mode that delivers nothing
        ErrorNoHalt("[Auris] capture_only needs a newer module binary, ignoring it\n")
    end
    if cfg.openai_api_key ~= "" then return "remote" end
    -- Without the probes the old behaviour stands: try the model, fail if absent
    if not capable then return "local" end
    local reason = localBlocker(cfg)
    if reason then return "capture", reason end
    return "local"
end

-- nil until Boot succeeds, so a doctor command can tell "not running" apart
---@return string|nil mode "local" | "remote" | "capture"
function Auris.Mode()
    return Auris._mode
end
