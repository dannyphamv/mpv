local retries = {}
local last_path = nil

mp.register_event("start-file", function()
    last_path = mp.get_property("path")
end)

mp.register_event("file-loaded", function()
    if last_path then retries[last_path] = nil end
end)

mp.register_event("end-file", function(e)
    if e.reason ~= "error" or not last_path then return end
    if not last_path:match("^https?://") then return end

    local n = (retries[last_path] or 0) + 1
    if n > 3 then
        retries[last_path] = nil
        return
    end
    retries[last_path] = n

    local p = last_path
    mp.osd_message("Load failed, retrying (" .. n .. "/3)...", 3)
    mp.add_timeout(1, function()
        if mp.get_property_bool("idle-active") then
            mp.commandv("loadfile", p)
        end
    end)
end)