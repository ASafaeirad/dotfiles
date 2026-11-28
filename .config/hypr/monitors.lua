-- Monitor layout profiles.
--
-- Quickshell's Displays settings save one layout per connected external monitor,
-- keyed by its EDID description, into quickshell/monitors/<slug>.lua, plus
-- quickshell/monitors/single.lua for the laptop panel alone. Profile rules match
-- outputs by `desc:`, so a monitor gets its layout on any port.
--
-- Hyprland keeps monitor rules until a config reload, so a different profile can
-- only take effect through `hyprctl reload`: we reload whenever the profile this
-- load picked no longer matches the connected monitors.

-- Fallback for outputs no profile covers (e.g. an unknown monitor).
hl.monitor({ output = "", mode = "highres", position = "auto", scale = 1 })

local function is_internal(name)
    return name:match("^eDP%-") or name:match("^LVDS%-") or name:match("^DSI%-")
end

-- Must match Monitors.profileSlug() in the Quickshell config.
local function slug(text)
    return (text:lower():gsub("[^%w]+", "-"):gsub("^%-+", ""):gsub("%-+$", ""))
end

-- Profile for the connected monitors, or nil while outputs are still unknown
-- (the first load at boot); `gone` is an output that is being unplugged.
local function wanted_profile(gone)
    local monitors = hl.get_monitors({ all = true })
    if #monitors == 0 then
        return nil
    end
    for _, m in ipairs(monitors) do
        if m.name ~= gone and not is_internal(m.name) and not m.name:match("^FALLBACK") then
            return slug(m.description ~= "" and m.description or m.name)
        end
    end
    return "single"
end

local loaded = wanted_profile()
if loaded then
    -- A missing profile leaves the fallback rule in charge, which keeps the
    -- laptop panel on.
    pcall(require, "quickshell/monitors/" .. loaded)
end

local function sync(gone)
    if wanted_profile(gone) ~= loaded then
        hl.exec_cmd("hyprctl reload")
    end
end

hl.on("monitor.added", function()
    sync()
end)
hl.on("monitor.removed", function(m)
    sync(m and m.name)
end)
hl.on("hyprland.start", function()
    sync()
end)
