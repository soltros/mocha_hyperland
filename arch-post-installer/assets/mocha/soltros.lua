-- Hyprland desktop settings managed by arch-post-installer.
local home = os.getenv("HOME")
local dataHome = os.getenv("XDG_DATA_HOME")
if not dataHome or dataHome == "" then dataHome = home .. "/.local/share" end
local flatpakUser = dataHome .. "/flatpak/exports/share"
local flatpakSystem = "/var/lib/flatpak/exports/share"
local dirs = { flatpakUser, flatpakSystem }
local seen = { [flatpakUser] = true, [flatpakSystem] = true }
local currentDirs = os.getenv("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
for path in currentDirs:gmatch("[^:]+") do
  if not seen[path] then table.insert(dirs, path); seen[path] = true end
end

hl.env("XDG_DATA_DIRS", table.concat(dirs, ":"))
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_STYLE_OVERRIDE", "kvantum")
hl.env("GTK_THEME", "catppuccin-mocha-blue-standard")
hl.env("XCURSOR_THEME", "catppuccin-mocha-dark-cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Keep the LG (DP-1) to the left of the Acer (DP-3).
hl.monitor({ output = "DP-1", mode = "preferred", position = "0x0", scale = 1 })
hl.monitor({ output = "DP-3", mode = "preferred", position = "auto-right", scale = 1 })

hl.config({
  general = {
    gaps_in = 6,
    gaps_out = 12,
    border_size = 2,
    col = { active_border = "rgba(cba6f7ee)", inactive_border = "rgba(45475aaa)" },
    resize_on_border = true,
    allow_tearing = false,
    layout = "dwindle",
  },
  decoration = {
    rounding = 0,
    active_opacity = 1.0,
    inactive_opacity = 0.96,
    shadow = { enabled = true, range = 8, render_power = 3, color = "rgba(11111bee)" },
    blur = { enabled = true, size = 5, passes = 2, vibrancy = 0.12 },
  },
  animations = { enabled = true },
  dwindle = { preserve_split = true },
  misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0 },
  input = { kb_layout = "us", follow_mouse = 1, sensitivity = 0, touchpad = { natural_scroll = true } },
})

-- Kitty should always join the tiling layout when launched.
hl.window_rule({ match = { class = "^kitty$" }, tile = true })

hl.on("hyprland.start", function()
  hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_DATA_DIRS")
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_DATA_DIRS")
  hl.exec_cmd("xsettingsd")
  local quickshellPath = dataHome .. "/hyprshell/quickshell"
  hl.exec_cmd("HYPRSHELL_THEME=mocha quickshell --path '" .. quickshellPath .. "'")
  hl.exec_cmd("hyprpaper")
  hl.exec_cmd("hypridle")
  hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
end)

local mod = "SUPER"
hl.bind(mod .. " + RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind(mod .. " + SPACE", hl.dsp.exec_cmd("fuzzel"))
hl.bind("CTRL + SUPER + SPACE", hl.dsp.exec_cmd("quickshell --path '" .. dataHome .. "/hyprshell/quickshell' ipc call appMenu toggle"))
hl.bind(mod .. " + E", hl.dsp.exec_cmd("thunar"))
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + W", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())
hl.bind(mod .. " + M", hl.dsp.exit())
hl.bind(mod .. " + L", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))
hl.bind(mod .. " + SHIFT + L", hl.dsp.exec_cmd("loginctl lock-session && systemctl suspend"))
hl.bind(mod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down", hl.dsp.focus({ direction = "down" }))
for i = 1, 10 do
  local key = i % 10
  hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + bracketright", hl.dsp.exec_cmd("quickshell --path '" .. dataHome .. "/hyprshell/quickshell' ipc call keybinds toggle"))
hl.bind(mod .. " + SHIFT + left", hl.dsp.exec_cmd("hyprctl dispatch movewindow mon:-1"))
hl.bind(mod .. " + SHIFT + right", hl.dsp.exec_cmd("hyprctl dispatch movewindow mon:+1"))
hl.bind(mod .. " + F12", hl.dsp.exec_cmd("quickshell --path '" .. dataHome .. "/hyprshell/quickshell' ipc call tvMode toggle"))
hl.bind("Print", hl.dsp.exec_cmd([[bash "$HOME/.local/bin/soltros-region-shot"]]))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(mod .. " + ALT_L", hl.dsp.window.resize(), { mouse = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })
