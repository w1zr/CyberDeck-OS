-- CyberDeck OS: Hyprland desktop (Hyprland 0.57+ Lua config). Installed as
-- /usr/share/cyberdeck/hypr/cyberdeck.lua by the cyberdeck-desktop package (updates replace it);
-- ~/.config/hypr/hyprland.lua loads it.
-- Colors come from the active CyberDeck theme (cyberdeck-theme writes cyberdeck_colors.lua).
-- Change themes: Super+T, or run: cyberdeck-theme midnight|cyber|mono|...
-- Your own changes: ~/.config/hypr/user.lua (loaded last, kept across CyberDeck updates).

local home = os.getenv("HOME")
local ok, c = pcall(dofile, home .. "/.config/hypr/cyberdeck_colors.lua")
if not ok then
    c = { accent = "rgba(6ea8ffff)", accent2 = "rgba(7c8494ff)", border = "rgba(181b22aa)" }
end
-- Gaps, rounding, transparency, blur, animations, scale: CyberDeck Settings (cyberdeck-apply).
local look = { gaps_in = 6, gaps_out = 14, rounding = 14, active_opacity = 0.96,
               inactive_opacity = 0.88, blur = true, blur_size = 8, blur_passes = 3,
               blur_vibrancy = 0.17, blur_brightness = 0.8172, blur_contrast = 0.8916,
               animations = true, shadows = true, quick_motion = false, scale = 1,
               layout = "dwindle", split_width_multiplier = 1.5, master_orientation = "left",
               master_mfact = 0.55, border_size = 2, border_style = "gradient", dim_inactive = false,
               dim_strength = 0.15, follow_mouse = 1, kb_layout = "us", sensitivity = 0,
               natural_scroll = false, touchpad_natural_scroll = true, tap_to_click = true,
               cursor_size = 24, wobble = false, wobble_intensity = 0.3, wobble_stiffness = 200,
               wobble_damping = 12, infinite_desktop = false }
local ok2, l = pcall(dofile, home .. "/.config/hypr/cyberdeck_look.lua")
if ok2 and type(l) == "table" then for k, v in pairs(l) do look[k] = v end end

-- Scale 1 by default ("auto" picked 2x in VirtualBox). Change it in CyberDeck Settings > System.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = look.scale })

hl.env("XCURSOR_SIZE", tostring(look.cursor_size))       -- Settings > System > Cursor size
hl.env("HYPRCURSOR_SIZE", tostring(look.cursor_size))
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
-- NVIDIA's own driver (installed when the PC has a supported NVIDIA card): what Hyprland needs
local nv = io.open("/sys/module/nvidia_drm", "r")
if nv then
    nv:close()
    hl.env("LIBVA_DRIVER_NAME", "nvidia")
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
    hl.env("NVD_BACKEND", "direct")
    hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
end
hl.env("GDK_BACKEND", "wayland,x11")
-- Virtual machines: GTK 4's GPU renderer can lose its connection on their emulated 3D, so GTK
-- apps draw on the CPU there (real hardware keeps the GPU renderer).
local vf = io.popen("systemd-detect-virt --vm 2>/dev/null")
if vf then
    local virt = vf:read("*l")
    vf:close()
    if virt and virt ~= "" and virt ~= "none" then hl.env("GSK_RENDERER", "cairo") end
end

---------------- start-up ----------------
hl.on("hyprland.start", function()
    -- theme colors, bar settings, then the desktop shell: bar, dock, notifications, password prompts
    hl.exec_cmd("cyberdeck-apply --start")
    hl.exec_cmd("cyberdeck-wallpaper --restore")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("cyberdeck-bluetooth-agent")     -- Bluetooth pairing codes, asked in the Bluetooth panel
    -- XWayland sometimes never comes up at login; this notices and restarts it so X11 apps open
    hl.exec_cmd("/usr/local/lib/cyberdeck/xwayland-check")
    -- virtual machines: the screen follows the VM window's size (exits at once on real hardware)
    hl.exec_cmd("/usr/local/lib/cyberdeck/vm-resize")
end)

---------------- look ----------------
hl.config({
    general = {
        gaps_in = look.gaps_in,
        gaps_out = look.gaps_out,
        border_size = look.border_size,
        col = {
            -- Settings > Windows > Border: gradient, accent, subtle (barely there) or off
            active_border = (look.border_style == "gradient") and { colors = { c.accent, c.accent2 }, angle = 45 }
                            or (look.border_style == "subtle") and c.border or c.accent,
            inactive_border = c.border,
        },
        resize_on_border = true,
        layout = look.layout,
    },
    decoration = {
        rounding = look.rounding,
        rounding_power = 2,
        active_opacity = look.active_opacity,
        inactive_opacity = look.inactive_opacity,
        fullscreen_opacity = 1.0,
        dim_inactive = look.dim_inactive,
        dim_strength = look.dim_strength,
        shadow = { enabled = look.shadows, range = 18, render_power = 3, color = 0x66000000 },
        -- Settings > Motion > Wobbly windows: windows bend like jelly while they move
        wobble = { enabled = look.wobble, intensity = look.wobble_intensity,
                   stiffness = look.wobble_stiffness, damping = look.wobble_damping },
        blur = {
            enabled = look.blur,
            size = look.blur_size,
            passes = look.blur_passes,
            new_optimizations = true,
            ignore_opacity = true,
            xray = false,
            popups = true,
            vibrancy = look.blur_vibrancy,       -- Settings > Look > Glass (liquid: brighter, more colour)
            brightness = look.blur_brightness,
            contrast = look.blur_contrast,
        },
    },
    animations = { enabled = look.animations },
    dwindle = { preserve_split = true, split_width_multiplier = look.split_width_multiplier },
    master = { orientation = look.master_orientation, mfact = look.master_mfact, new_status = "slave" },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        animate_manual_resizes = true,
        allow_session_lock_restore = true,   -- a backup locker can take over (see cyberdeck-lock)
    },
    cursor = { no_hardware_cursors = true },   -- needed in virtual machines; harmless on real GPUs
    input = {
        kb_layout = look.kb_layout,
        follow_mouse = look.follow_mouse,
        sensitivity = look.sensitivity,
        natural_scroll = look.natural_scroll,
        touchpad = { natural_scroll = look.touchpad_natural_scroll, tap_to_click = look.tap_to_click },
    },
})

-- Motion curves (Settings > Motion picks which are used where; cyberdeck-apply writes look.motion).
-- md_*: Material 3 motion tokens - emphasized decelerate (arriving), emphasized accelerate
-- (leaving) and standard (moving in place). Springs: pop (firm) and bounce (playful overshoot).
hl.curve("md_decel", { type = "bezier", points = { {0.05, 0.7}, {0.1, 1} } })
hl.curve("md_accel", { type = "bezier", points = { {0.3, 0}, {0.8, 0.15} } })
hl.curve("md_std", { type = "bezier", points = { {0.2, 0}, {0, 1} } })
hl.curve("calm", { type = "bezier", points = { {0.4, 0}, {0.2, 1} } })
hl.curve("smooth", { type = "bezier", points = { {0.25, 1}, {0.5, 1} } })
hl.curve("pop", { type = "spring", mass = 1, stiffness = 260, damping = 22 })
hl.curve("bounce", { type = "spring", mass = 1, stiffness = 190, damping = 13 })
-- Settings > Motion > Feel and Bounce
hl.curve("cd_inout", { type = "bezier", points = { {0.65, 0}, {0.35, 1} } })
hl.curve("cd_expr", { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
hl.curve("cd_linear", { type = "bezier", points = { {0, 0}, {1, 1} } })
hl.curve("cd_soft", { type = "spring", mass = 1, stiffness = 230, damping = 19 })
hl.curve("cd_very", { type = "spring", mass = 1, stiffness = 170, damping = 9 })
if type(look.motion) == "table" then
    for _, a in ipairs(look.motion) do hl.animation(a) end
elseif look.quick_motion then
    -- Light effects (virtual machines, slow graphics): short, simple motion
    hl.animation({ leaf = "windows", enabled = true, speed = 2, bezier = "smooth", style = "popin 92%" })
    hl.animation({ leaf = "border", enabled = false })
    hl.animation({ leaf = "fade", enabled = true, speed = 2, bezier = "smooth" })
    hl.animation({ leaf = "layers", enabled = true, speed = 2, bezier = "smooth" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "smooth", style = "slide" })
else
    hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, spring = "pop", style = "popin 85%" })
    hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "smooth", style = "popin 85%" })
    hl.animation({ leaf = "border", enabled = true, speed = 6, bezier = "smooth" })
    hl.animation({ leaf = "fade", enabled = true, speed = 4, bezier = "smooth" })
    hl.animation({ leaf = "layers", enabled = true, speed = 4, bezier = "smooth" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "smooth", style = "slide" })
end

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---------------- blur behind the bar, launcher and notifications ----------------
for _, ns in ipairs({ "waybar", "rofi", "cyberdeck-shell", "cyberdeck-notifications", "cyberdeck-dock",
                       "cyberdeck-island",
                       "cyberdeck-widgets" }) do
    hl.layer_rule({ name = "glass-" .. ns, match = { namespace = "^" .. ns .. "$" },
                    blur = look.blur, ignore_alpha = 0.0 })
end

-- CyberDeck's bar, dock, cards and popups animate themselves (Settings > Motion); Hyprland's
-- own layer slide on top of that made them jump twice
hl.layer_rule({ name = "cyberdeck-own-motion", match = { namespace = "^cyberdeck-.*$" }, no_anim = true })

---------------- window rules ----------------
hl.window_rule({ name = "popup", match = { class = "^(cyberdeck-popup)$" },
    float = true, size = "760 660", center = true })
hl.window_rule({ name = "float-tools",
    match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol|blueman-manager|nm-connection-editor)$" },
    float = true, size = "760 520" })
-- (foot's own see-through background comes from the theme / Transparency setting)

---------------- keys (Super = the Windows key) ----------------
local mod = "SUPER"
local function run(cmd) return hl.dsp.exec_cmd(cmd) end

hl.bind(mod .. " + Return", run("cyberdeck-terminal"))     -- Kitty, foot or Alacritty (Settings > Apps)
hl.bind(mod .. " + Space", run("cyberdeck-menu"))           -- the CyberDeck Menu
hl.bind(mod .. " + D", run("cyberdeck-menu"))               -- the CyberDeck Menu too
hl.bind(mod .. " + E", run("cyberdeck-files"))             -- CyberDeck Files
hl.bind(mod .. " + B", run("firefox"))
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + I", run("cyberdeck-settings"))
hl.bind(mod .. " + slash", run("cyberdeck-keys"))
hl.bind(mod .. " + T", run("cyberdeck-theme --pick"))
hl.bind(mod .. " + W", run("cyberdeck-wallpaper --pick"))
hl.bind(mod .. " + Tab", run("qs -c cyberdeck ipc call overview toggle"))   -- workspace overview
hl.bind(mod .. " + N", run("cyberdeck-notify"))            -- notifications and quick settings
hl.bind(mod .. " + L", run("loginctl lock-session"))   -- hypridle runs cyberdeck-lock
hl.bind(mod .. " + X", run("cyberdeck-power-menu"))
hl.bind(mod .. " + SHIFT + Return", run("cyberdeck-showcase"))
hl.bind(mod .. " + SHIFT + S", run("hyprshot -m region --clipboard-only"))
hl.bind("Print", run("hyprshot -m output -o " .. home .. "/Pictures"))
hl.bind(mod .. " + CTRL + V", run("cyberdeck-clipboard"))  -- clipboard history (CyberDeck chooser)

for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. " + " .. d, hl.dsp.focus({ direction = d }))
    hl.bind(mod .. " + SHIFT + " .. d, hl.dsp.window.move({ direction = d }))
end
for i = 1, 9 do
    hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

local media = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), media)
hl.bind("XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), media)
hl.bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), media)
hl.bind("XF86MonBrightnessUp", run("brightnessctl -e4 -n2 set 5%+"), media)
hl.bind("XF86MonBrightnessDown", run("brightnessctl -e4 -n2 set 5%-"), media)
hl.bind("XF86AudioPlay", run("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", run("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", run("playerctl previous"), { locked = true })

---------------- infinite desktop (Settings > Windows > Infinite desktop) ----------------
-- The "canvas" workspace (Super+C) is an endless desktop: its windows float, and the view
-- pans over them. Super+Ctrl+arrows pan, Super+Ctrl+Home goes back to the start; dragging or
-- scrolling an empty spot pans too, and a minimap shows where everything is (the CyberDeck
-- desktop's InfiniteDesktop.qml calls cd_pan). Panning moves every window on the canvas by the same amount.
cd_canvas = cd_canvas or { x = 0, y = 0 }
function cd_pan(dx, dy)
    dx, dy = math.floor(dx + 0.5), math.floor(dy + 0.5)
    if dx == 0 and dy == 0 then return end
    for _, w in ipairs(hl.get_windows()) do
        if w.workspace and w.workspace.name == "canvas" then
            hl.dispatch(hl.dsp.window.move({ x = dx, y = dy, relative = true, window = "address:" .. w.address }))
        end
    end
    cd_canvas.x = cd_canvas.x + dx
    cd_canvas.y = cd_canvas.y + dy
end
function cd_pan_home() cd_pan(-cd_canvas.x, -cd_canvas.y) end
if look.infinite_desktop then
    -- windows open floating, centred, at a comfortable size (move them anywhere afterwards)
    hl.window_rule({ name = "canvas-float", match = { workspace = "name:canvas" }, float = true,
                     size = "1100 700", center = true })
    hl.bind(mod .. " + C", hl.dsp.focus({ workspace = "name:canvas" }))
    hl.bind(mod .. " + SHIFT + C", hl.dsp.window.move({ workspace = "name:canvas" }))
    hl.bind(mod .. " + CTRL + left", function() cd_pan(400, 0) end)
    hl.bind(mod .. " + CTRL + right", function() cd_pan(-400, 0) end)
    hl.bind(mod .. " + CTRL + up", function() cd_pan(0, 300) end)
    hl.bind(mod .. " + CTRL + down", function() cd_pan(0, -300) end)
    hl.bind(mod .. " + CTRL + Home", cd_pan_home)
end

---------------- your own settings ----------------
pcall(dofile, home .. "/.config/hypr/user.lua")
