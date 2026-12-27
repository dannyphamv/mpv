local START_TIMEOUT = 30  -- seconds to begin playback
local AUDIO_TIMEOUT = 3   -- seconds without working audio

local url, resume_at
local tries, waited, silent = 0, 0, 0
local loaded = false
local timer

local function reload(reason)
    tries = tries + 1
    local pos = mp.get_property_number("time-pos")
    if pos and pos > 5 then resume_at = pos end
    mp.msg.warn(reason .. ", reload " .. tries)
    mp.osd_message("Watchdog: " .. reason .. ", reloading (attempt " .. tries .. ")", 4)
    waited, silent = 0, 0
    mp.commandv("playlist-play-index", "current")
end

local function check()
    if not loaded then
        waited = waited + 1
        if waited >= START_TIMEOUT then reload("playback did not start") end
        return
    end

    if mp.get_property_bool("pause") or mp.get_property_bool("eof-reached")
        or mp.get_property_bool("seeking") then
        return
    end

    local no_audio = mp.get_property("aid") ~= "no"
        and mp.get_property_native("audio-params") == nil
    silent = no_audio and silent + 1 or 0

    if silent >= AUDIO_TIMEOUT then reload("no audio") end
end

timer = mp.add_periodic_timer(1, check)
timer:kill()

mp.register_event("start-file", function()
    timer:kill()
    loaded = false
    waited, silent = 0, 0

    local path = mp.get_property("path", "")
    if not path:match("^https?://") then return end
    if path ~= url then
        url, tries, resume_at = path, 0, nil
    end
    timer:resume()
end)

mp.add_hook("on_load", 50, function()
    if resume_at and mp.get_property("path") == url then
        mp.set_property("file-local-options/start", tostring(resume_at))
    end
end)

mp.register_event("file-loaded", function()
    loaded = true
    resume_at = nil
end)

mp.register_event("end-file", function()
    timer:kill()
end)