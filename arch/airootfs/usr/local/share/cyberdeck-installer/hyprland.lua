-- CyberOS live USB: the installer session (Hyprland 0.57+ Lua config).
-- The live USB boots straight into this: the CyberOS wallpaper, the installer (Calamares) and a
-- small CyberOS bar with a command prompt, Restart and Shut down. Nothing else runs here.
-- Only on the live USB: the installer removes this folder and its login session from installed
-- systems. (Test builds can boot into the full live desktop instead: LIVE_MODE in arch/local.conf.)

local dir = "/usr/local/share/cyberdeck-installer"
local accent = "rgba(6ea8ffff)"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
-- virtual machines: Qt and GTK draw on the CPU (their emulated 3D rejects GPU buffers)
local vf = io.popen("systemd-detect-virt --vm 2>/dev/null")
if vf then
    local virt = vf:read("*l")
    vf:close()
    if virt and virt ~= "" and virt ~= "none" then
        hl.env("QT_QUICK_BACKEND", "software")
        hl.env("GSK_RENDERER", "cairo")
    end
end

hl.on("hyprland.start", function()
    hl.exec_cmd("swaybg -m fill -i /usr/share/backgrounds/cyberdeck/cyberdeck.png")
    hl.exec_cmd("qs -p " .. dir .. "/shell/shell.qml")
    hl.exec_cmd("cyberdeck-install")
    hl.exec_cmd("/usr/local/lib/cyberdeck/vm-resize")    -- VMs: the screen follows the window size
    hl.exec_cmd(dir .. "/fit")                            -- the installer always fits above the bar
end)

hl.config({
    general = {
        gaps_in = 0, gaps_out = 0, border_size = 2,
        col = { active_border = accent, inactive_border = "rgba(181b22aa)" },
    },
    decoration = {
        rounding = 14,
        shadow = { enabled = true, range = 40, render_power = 3, color = 0xaa000000 },
        blur = { enabled = false },
    },
    animations = { enabled = true },
    input = { kb_layout = "us", follow_mouse = 1 },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0 },
    cursor = { no_hardware_cursors = true },
})

-- the installer and its dialogs float in the middle at their own size, like on the desktop
hl.window_rule({ name = "installer", match = { class = "^(calamares|io.calamares.calamares)$" },
                 float = true, center = true })
-- the command prompt: a floating terminal over the installer
hl.window_rule({ name = "prompt", match = { class = "^(cyberdeck-prompt)$" },
                 float = true, size = "900 560", center = true })

local function run(cmd) return hl.dsp.exec_cmd(cmd) end
local prompt = dir .. "/prompt"
hl.bind("SUPER + C", run(prompt))                -- command prompt (shown in the bar)
hl.bind("CTRL + ALT + T", run(prompt))           -- the usual Linux shortcut does the same
hl.bind("SUPER + Q", hl.dsp.window.close())      -- close the focused window (e.g. the prompt)
