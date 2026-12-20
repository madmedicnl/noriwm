-- Fixed palette (docs/super-overlay-design.md): 1px hairlines, focused a step brighter.
local theme = {
    active_border   = "rgba(5e5f63ff)",
    inactive_border = "rgba(26282cff)",
}


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "1",
    disabled = false,
})

-- Machine-specific layout (optional): put hl.monitor({...}) calls in
-- ~/.config/hypr/monitors.lua. Missing file = catch-all rule above.
do
    local cfg = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
    local f = cfg .. "/hypr/monitors.lua"
    if io.open(f, "r") then dofile(f) end
end


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "kitty"
local fileManager = "nemo"


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
hl.on("hyprland.start", function () 
  hl.exec_cmd("~/.config/quickshell/scripts/set-wallpaper.sh --start & hypridle")
  hl.exec_cmd("quickshell -p ~/.config/quickshell/shell.qml")
  -- Clipboard history for the overlay's clipboard tile (text + images).
  hl.exec_cmd("wl-paste --type text --watch cliphist -max-items 200 store")
  hl.exec_cmd("wl-paste --type image --watch cliphist -max-items 200 store")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Classic")


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
    general = {
        -- Outer gap matches the floating bar's 10px edge offset; inner 5 → 10 between windows.
        gaps_in  = 5,
        -- The bar already reserves left-side clearance for maximized windows.
        gaps_out = { top = 10, right = 10, bottom = 10, left = 10 },

        border_size = 1,

        col = {
            active_border = theme.active_border,
            inactive_border = theme.inactive_border,
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,
        -- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        -- Panel family: panels 18, tiles 12.
        rounding       = 14,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 24,
            render_power = 3,
            offset       = { 0, 6 },
            color        = 0x55000000,
            color_inactive = 0x33000000,
        },

        blur = {
            enabled = true,
            xray = true,
            special = false,
            new_optimizations = true,
            -- Subtle: only translucent layers use it; windows are opaque.
            size = 6,
            passes = 2,
            brightness = 1,
            noise = 0.02,
            contrast = 0.9,
            vibrancy = 0.15,
            vibrancy_darkness = 0.2,
            popups = false,
            popups_ignorealpha = 0.6,
            input_methods = true,
            input_methods_ignorealpha = 0.8
        },
    },

    animations = {
        enabled = true,
    },
})

-- Motion rules: ~200–260ms ease-out in, slightly faster ease-in out (speed is in 100ms).
hl.curve("easeOut",    { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })   -- ~OutCubic/OutExpo
hl.curve("easeIn",     { type = "bezier", points = { {0.55, 0}, {1, 0.45} } })   -- ~InCubic
hl.curve("springOut",  { type = "bezier", points = { {0.34, 1.3}, {0.64, 1} } }) -- small overshoot, size morphs

hl.animation({ leaf = "border",              enabled = true, speed = 2.2, bezier = "easeOut" })
hl.animation({ leaf = "windowsIn",           enabled = true, speed = 2.4, bezier = "easeOut",   style = "popin 92%" })
hl.animation({ leaf = "fadeIn",              enabled = true, speed = 2.2, bezier = "easeOut" })
hl.animation({ leaf = "windowsOut",          enabled = true, speed = 1.6, bezier = "easeIn",    style = "popin 94%" })
hl.animation({ leaf = "fadeOut",             enabled = false })  -- no fade on close
hl.animation({ leaf = "windowsMove",         enabled = true, speed = 2.6, bezier = "springOut", style = "slide" })
hl.animation({ leaf = "workspaces",          enabled = true, speed = 2.6, bezier = "easeOut",   style = "slide" })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 2.4, bezier = "easeOut",   style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 1.6, bezier = "easeIn",    style = "slidevert" })
hl.animation({ leaf = "layersIn",            enabled = true, speed = 2.2, bezier = "easeOut",   style = "fade" })
hl.animation({ leaf = "layersOut",           enabled = true, speed = 1.6, bezier = "easeIn",    style = "fade" })

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = true, -- If true disables the random hyprland logo / anime girl background. :(
        -- If the lock client ever dies, a restarted quickshell can take the
        -- lock back over (the session stays locked meanwhile).
        allow_session_lock_restore = true,
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",
        -- Left Alt → Mod3 (window binds); see keymap.xkb.
        kb_file    = os.getenv("HOME") .. "/.config/hypr/keymap.xkb",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Super is only the overlay (+ workspaces)
-- Left Alt is its own modifier (Mod3, see keymap.xkb): window and app binds
-- live there so Right Alt stays plain Alt for apps.
local winMod  = "MOD3"

-- Super overlay (docs/super-overlay.md → Modes / Keys).
-- Hold Super → peek, release → hide: Quickshell watches Super itself
-- (scripts/super-watch.py), so there is no Super_L bind here.
-- Super+<key> → GlobalShortcut in quickshell/shell.qml (in-process, no spawn).
local function qs(name) return hl.dsp.global("quickshell:" .. name) end
-- Latch tiles (keyboard grab; stays open after Super is released).
hl.bind(mainMod .. " + R", qs("launcher"))
hl.bind(mainMod .. " + V", qs("clipboard"))
hl.bind(mainMod .. " + W", qs("wifi"))
hl.bind(mainMod .. " + B", qs("bt"))
hl.bind(mainMod .. " + N", qs("notifications"))
-- Instant toggles (peek stays until Super is released).
hl.bind(mainMod .. " + M", qs("toggle-dnd"))
hl.bind(mainMod .. " + C", qs("toggle-caffeine"))
hl.bind(mainMod .. " + SHIFT + W", qs("toggle-wifi"))
hl.bind(mainMod .. " + SHIFT + B", qs("toggle-bt"))
-- Wallpaper wheel: hold Super, Y opens it; Super release applies.
hl.bind(mainMod .. " + Y", qs("wheel"))
-- Lock (the overlay morphs into it).
hl.bind(mainMod .. " + L", qs("lock"))
-- Workspaces (peek stays up and shows the dots).
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Apps (left Alt).
hl.bind(winMod .. " + return", hl.dsp.exec_cmd(terminal))
hl.bind(winMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(winMod .. " + P", hl.dsp.exec_cmd("pkill -x hyprpicker || hyprpicker -a"))
hl.bind(winMod .. " + S", hl.dsp.exec_cmd("pkill -x slurp || hyprshot -m region --clipboard-only"))
-- Screen recording (toggle; either one stops). Saves to ~/Videos/Recordings.
local record = "bash ~/.config/quickshell/scripts/record.sh "
hl.bind(winMod .. " + R",         hl.dsp.exec_cmd(record .. "full"))
hl.bind(winMod .. " + SHIFT + R", hl.dsp.exec_cmd(record .. "region"))
hl.bind(winMod .. " + Space",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(winMod .. " + SHIFT + Space", hl.dsp.window.move({ workspace = "special:magic" }))

-- Window binds (left Alt).
local function toggleFloating()
    local window = hl.get_active_window()
    if not window then return end
    if window.floating then
        hl.dispatch(hl.dsp.window.float({ action = "unset", window = window }))
        return
    end

    local monitor = hl.get_active_monitor()
    hl.dispatch(hl.dsp.window.float({ action = "set", window = window }))
    if monitor then
        hl.dispatch(hl.dsp.window.resize({
            window = window,
            x = math.floor(monitor.width / monitor.scale * 0.75),
            y = math.floor(monitor.height / monitor.scale * 0.75),
        }))
        hl.dispatch(hl.dsp.window.center({ window = window }))
    end
end
hl.bind(winMod .. " + Q", hl.dsp.window.close())
hl.bind(winMod .. " + V", toggleFloating)
hl.bind(winMod .. " + T", toggleFloating)
hl.bind(winMod .. " + SHIFT + P", hl.dsp.window.pseudo())
hl.bind(winMod .. " + F",         hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(winMod .. " + CTRL + F",  hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(winMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle", layout_aware = false }))

-- Focus / swap / resize (40px steps, hold to repeat).
hl.bind(winMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(winMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(winMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(winMod .. " + J", hl.dsp.focus({ direction = "down" }))
hl.bind(winMod .. " + SHIFT + H", hl.dsp.window.swap({ direction = "left" }))
hl.bind(winMod .. " + SHIFT + J", hl.dsp.window.swap({ direction = "down" }))
hl.bind(winMod .. " + SHIFT + K", hl.dsp.window.swap({ direction = "up" }))
hl.bind(winMod .. " + SHIFT + L", hl.dsp.window.swap({ direction = "right" }))
hl.bind(winMod .. " + CTRL + H", hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
hl.bind(winMod .. " + CTRL + J", hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
hl.bind(winMod .. " + CTRL + K", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })
hl.bind(winMod .. " + CTRL + L", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })

-- Move/resize windows with left Alt + LMB/RMB.
hl.bind(winMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(winMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+ && quickshell -p ~/.config/quickshell/shell.qml ipc call osd brightness"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%- && quickshell -p ~/.config/quickshell/shell.qml ipc call osd brightness"),                  { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

-- Keep tiled windows at their preferred size, centered in their tile.
-- hl.window_rule({ name = "centered-pseudotiles", match = { class = ".*" }, pseudo = true })

hl.window_rule({match = {class = "^kitty$" }, no_blur = false })
hl.window_rule({ match = { class = "^recordly$" }, no_blur = true, opaque = true, border_size = 0, no_shadow = true, float = true, pin = true })
-- pod draws its own rounded device frame on a transparent window: no blur/shadow/border behind the corners
hl.window_rule({ match = { class = "^pod$" }, no_blur = true, border_size = 0, no_shadow = true, float = true })
-- hl.layer_rule({ match = { namespace = "^(quickshell.*)$" }, blur = true, ignore_alpha = 0 })


local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- The super overlay animates itself; blur only behind its glass tiles
-- (tile alpha .78 passes; the dim scrim + shadows stay under .6).
hl.layer_rule({
    name = "quickshell-overlay",
    match = { namespace = "^quickshell-overlay$" },
    no_anim = true,
    blur = true,
    ignore_alpha = 0.6,
    xray = false,
})

-- The volume / brightness OSD reuses the overlay's glass level tile.
hl.layer_rule({
    name = "quickshell-osd-glass",
    match = { namespace = "^quickshell-osd$" },
    blur = true,
    ignore_alpha = 0.6,
    xray = false,
})

-- Toasts, OSD, wheel and the lock morph animate themselves.
hl.layer_rule({
    name = "quickshell-surfaces-motion",
    match = { namespace = "^quickshell-(toasts|osd|wallpaper|lock-morph)$" },
    no_anim = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})
