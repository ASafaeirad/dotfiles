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

-- Workspaces above the first group of ten are unreachable. The Super+N binds cover r~1..r~10,
-- and the bar and the overview each render one group of ten around the *active* workspace, so
-- a window parked above the band has no keybind, no bar button and no overview cell. The bar's
-- scroll binds (`focus +1`) are unbounded, so a session on an external output can leave
-- workspaces up there, and unplugging that output migrates them here still out of reach.
--
-- Fold them back onto the same number in the first group - 11 -> 1, 12 -> 2, ... 20 -> 10 - so
-- a window keeps the number it had and comes back on whatever monitor now owns it. A window
-- already sitting on the target workspace stays put; the two sets merge.
local WS_PER_GROUP = 10
local folding      = false

local function fold_out_of_band()
    if folding then return end
    folding = true

    local moves = {}
    for _, ws in ipairs(hl.get_workspaces()) do
        local id = ws.id -- nil for special workspaces, which have no group
        if id and id > WS_PER_GROUP then
            local target = ((id - 1) % WS_PER_GROUP) + 1
            for _, win in ipairs(hl.get_workspace_windows(ws)) do
                moves[#moves + 1] = { win = win, target = target }
            end
        end
    end

    -- Collected before moving: emptying a workspace destroys it, which would cut the
    -- iteration short halfway through.
    for _, m in ipairs(moves) do
        hl.dispatch(hl.dsp.window.move({ workspace = m.target, follow = false, window = m.win }))
    end

    folding = false
end

-- Hyprland migrates an orphaned workspace to a surviving output when its monitor goes away,
-- which is the moment an out-of-band workspace arrives here. Folding from this event rather
-- than from `monitor.removed` keeps it independent of whether `sync()` reloads, and a reload
-- would destroy a pending timer before it fired.
hl.on("workspace.move_to_monitor", function()
    fold_out_of_band()
end)

hl.on("monitor.added", function()
    sync()
end)
hl.on("monitor.removed", function(m)
    sync(m and m.name)
end)
hl.on("hyprland.start", function()
    sync()
end)

-- Also on every config load: the unplug path reloads to swap the monitor profile, so this
-- catches anything that slipped past the event above.
hl.timer(fold_out_of_band, { timeout = 2000, type = "oneshot" })
