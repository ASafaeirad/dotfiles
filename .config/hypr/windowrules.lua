-- Rules are evaluated top to bottom, so order matters.

hl.window_rule({ match = { class = "^([Bb]rave-browser|[Ff]irefox|[Cc]hromium|[Ff]irefox Beta)$" }, workspace = "2" })
hl.window_rule({ match = { class = "^([Cc]ode|[Cc]ursor|dev\\.zed\\.Zed)$" }, workspace = "3" })
hl.window_rule({ match = { class = "^([Ss]team)$" }, workspace = "6" })
hl.window_rule({ match = { class = "^([Ss]lack)$" }, workspace = "7" })
hl.window_rule({ match = { class = "^([Ss]potify)$" }, workspace = "8" })
hl.window_rule({ match = { class = "^(org\\.telegram\\.desktop|TelegramDesktop)$" }, workspace = "9" })
hl.window_rule({ match = { class = "^(pavucontrol)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^(blueman-manager)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^(lxappearance)$" }, float = true, size = { 760, 800 }, center = true })
hl.window_rule({ match = { class = "^(kvantummanager)$" }, float = true, size = { 760, 800 }, center = true })
hl.window_rule({ match = { class = "^(org\\.quickshell)$", title = "^(Skill Shell Settings)$" }, float = true, size = { 1100, 1000 }, center = true })
hl.window_rule({ match = { class = "^(zenity)$" }, float = true, size = { 640, 720 }, center = true })

-- agentbox: the nested Hyprland session agents drive for UI tests. Floating keeps it out
-- of the tiling layout; render_unfocused keeps it producing frames so `agentbox shot`
-- works while another workspace is up.
hl.window_rule({ match = { class = "^(aquamarine)$" }, float = true, center = true, render_unfocused = true })
hl.window_rule({ match = { class = "^(Gpick|Gcolor3|xcolor)$" }, float = true })
hl.window_rule({ match = { title = "^(Open File|Save File)$" }, float = true, max_size = { 1000, 700 }, center = true, })
hl.window_rule({ match = { title = "^(branchdialog|Picture-in-Picture|Picture in picture)$" }, float = true })
hl.window_rule({ match = { class = "^([Zz]athura)$" }, float = true, fullscreen = true })

hl.window_rule({
    match    = { class = "^(xdg-desktop-portal-gtk|org\\.freedesktop\\.impl\\.portal\\.desktop\\.gtk)$" },
    float    = true,
    max_size = { 1000, 700 },
    center   = true,
})

hl.window_rule({
    match = { class = "^([Cc]hromium)$", title = "^(Meet)( -)?(.*)$" },
    float = true,
    size  = { 480, 270 },
    move  = { "monitor_w-window_w-20", "monitor_h-window_h-20" },
})

hl.window_rule({
    match        = { class = "^(flyterm)$" },
    float        = true,
    size         = { 700, 500 },
    center       = true,
    border_color = "rgb(000000)",
    workspace    = "special:term",
})

-- pcmanfm's file-operation progress dialog asks for a comically large size.
-- Capping it below its own minimum makes Hyprland fall back to that minimum
hl.window_rule({
    match    = { class = "^(pcmanfm)$", title = "^((Moving|Copying|Trashing|Deleting|Restoring) files|Creating links to files|Changing attributes of files)$" },
    float    = true,
    max_size = { 900, 1 },
    center   = true,
})

-- Game mode sets general:allow_tearing, but that option only lifts the global ban: a window
-- also needs `immediate` before Hyprland will actually tear for it. Without this rule the
-- setting was inert, so game mode paid for tearing and got none of the latency back.
-- Scoped to fullscreen windows, which is the only place tearing is wanted.
hl.window_rule({ match = { fullscreen = true }, immediate = true })

-- flyterm's scratchpad is a lone overlay, and it swallows whatever is opened while it is up.
-- A window with no `workspace` rule of its own inherits it, because Hyprland maps a new
-- window onto whatever its monitor currently shows and an open special workspace counts.
-- A window that does carry a rule opens where it belongs but neither takes focus nor pulls
-- its workspace up, so it stays buried behind the scratchpad: invisible when flyterm is
-- fullscreen. Both are put where they would have landed with no scratchpad open, which also
-- slides the scratchpad away.
local FLYTERM_WS    = "special:term"
local FLYTERM_CLASS = "flyterm"

hl.on("window.open_early", function(win)
    if not win then return end

    -- flyterm is the only window that belongs on its scratchpad.
    if win.class == FLYTERM_CLASS or win.initial_class == FLYTERM_CLASS then return end

    local special = hl.get_active_special_workspace(win.monitor)
    if not special or special.name ~= FLYTERM_WS then return end

    local ws = win.workspace

    if ws and ws.name == FLYTERM_WS then
        -- Inherited the scratchpad. Moving follows by default, which focuses the real
        -- workspace and hides the scratchpad with it.
        local target = hl.get_active_workspace(win.monitor)
        if target and not target.special then
            hl.dispatch(hl.dsp.window.move({ workspace = target.addressable_name, window = win }))
        end
        return
    end

    -- Assigned elsewhere already: focusing it hides the scratchpad and brings its
    -- workspace up, which is what its own workspace rule does when nothing is in the way.
    hl.dispatch(hl.dsp.focus({ window = win }))
end)
