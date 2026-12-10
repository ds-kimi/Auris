-- Raw audio delivery: the Auris_Voice hook fires once per finished utterance
-- in every mode, so an addon that only wants audio has one hook to watch
-- whatever the server's transcription setup is.

---@param name string Unique subscriber name, e.g. "MyAddon_Replay"
---@param callback fun(ply: Player|nil, steamid64: string, audio: string, key: integer|nil)
---@param filter fun(ply: Player|nil, steamid64: string, audio: string, key: integer|nil): boolean|nil
function Auris.SubscribeVoice(name, callback, filter)
    local key = "Auris_VoiceSub_" .. name
    local existing = hook.GetTable()["Auris_Voice"]
    if Auris._config.debug and existing and existing[key] then
        MsgC(Color(255, 165, 0), "[Auris] WARNING: overwriting voice subscriber '" .. name .. "'\n")
    end
    if not filter then
        hook.Add("Auris_Voice", key, callback)
        return
    end
    hook.Add("Auris_Voice", key, function(ply, sid, audio, voiceKey)
        if filter(ply, sid, audio, voiceKey) then
            callback(ply, sid, audio, voiceKey)
        end
    end)
end

---@param name string
function Auris.UnsubscribeVoice(name)
    hook.Remove("Auris_Voice", "Auris_VoiceSub_" .. name)
end

-- Transcribing modes call this right before Auris_Transcription with the same
-- clip. A nil clip (audio cache miss) fires nothing: the hook promises audio.
---@param ply Player|nil nil when the speaker left before delivery
---@param sid string
---@param audio string|nil raw 16 kHz mono float32 PCM
---@param key integer|nil voice buffer key (negative entity index on sv_lan)
function Auris.FireVoice(ply, sid, audio, key)
    if not audio then return end
    hook.Run("Auris_Voice", ply, sid, audio, key)
end

-- Capture mode delivery: ply already passed the net boundary checks in feed.
-- FlushCapture applies the energy and Silero gates, so silence never fires.
---@param ply Player
function Auris.DeliverCapture(ply)
    local key = Auris.VoiceKey(ply)
    local pcm = auris.FlushCapture(key)
    if not pcm then return end
    Auris.FireVoice(ply, ply:SteamID64(), pcm, key)
end
