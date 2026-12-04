#!/usr/bin/env python3
"""Install Hyprland, Hyprshell, GTK, file manager, and user shell settings."""
import datetime
import os
from pathlib import Path
import shutil
import subprocess
import sys

from shell_settings import configure_shell


def install_hyprshell(root, home, write):
    data_home = Path(os.environ.get('XDG_DATA_HOME') or home / '.local/share')
    repo = data_home / 'hyprshell'
    if not repo.exists():
        repo.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run([
            'git', 'clone', '--depth=1', 'https://github.com/xjeffw/hyprshell.git', str(repo)
        ], check=True)
    shell_tweaks = {
        'CardPanel.qml': [('AlphaModifier.opacity:', None), ('radius: 0', 'radius: 12')],
        'BarSection.qml': [
            ('radius: 0', 'radius: height / 2'),
            ('color: Theme.sectionBackground', 'color: root.framed ? Theme.sectionBackground : "transparent"'),
            ('border.width: 1', 'border.width: root.framed ? 1 : 0'),
        ],
        'Tray.qml': [('radius: 0', 'radius: 5')],
    }
    for filename, replacements in shell_tweaks.items():
        path = repo / 'quickshell' / filename
        if not path.is_file():
            raise RuntimeError(f'Hyprshell checkout is missing {path}')
        text = path.read_text()
        for old, new in replacements:
            if new is None:
                text = '\n'.join(line for line in text.splitlines() if old not in line) + '\n'
            else:
                text = text.replace(old, new)
        write(path, text)

    section_path = repo / 'quickshell/BarSection.qml'
    section_text = section_path.read_text()
    if 'property bool framed: true' not in section_text:
        section_text = section_text.replace(
            'property string tooltipText: ""',
            'property string tooltipText: ""\n    property bool framed: true'
        )
    tooltip_start = '    ToolTip.visible: hoverHandler.hovered && root.tooltipText.length > 0'
    if tooltip_start in section_text:
        start = section_text.index(tooltip_start)
        end = section_text.index('\n}', start)
        custom_tooltip = '''    ToolTip {
        id: tooltip

        parent: root
        x: (root.width - width) / 2
        y: root.height + 6
        visible: hoverHandler.hovered && root.tooltipText.length > 0
        text: root.tooltipText
        delay: 500

        contentItem: Item {
            implicitWidth: Math.min(label.implicitWidth, 420) + 16
            implicitHeight: label.implicitHeight + 12

            Text {
                id: label

                anchors.centerIn: parent
                width: Math.min(implicitWidth, 420)
                text: tooltip.text
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }
        }

        background: Rectangle {
            color: Theme.base
            radius: 6
            border.width: 1
            border.color: Theme.surface1
        }
    }'''
        section_text = section_text[:start] + custom_tooltip + section_text[end:]
    write(section_path, section_text)

    shell_path = repo / 'quickshell/shell.qml'
    shell_text = shell_path.read_text()
    if 'KeybindsPopup {}' not in shell_text:
        shell_text = shell_text.replace('    NotificationManager {}', '    KeybindsPopup {}\n\n    NotificationManager {}')
        write(shell_path, shell_text)
    bar_path = repo / 'quickshell/Bar.qml'
    bar_text = bar_path.read_text()
    if 'TvModeButton {}' not in bar_text:
        bar_text = bar_text.replace('        Media {\n', '        TvModeButton {}\n\n        Media {\n')
    if 'NetworkIndicator {}' not in bar_text:
        bar_text = bar_text.replace(
            '        SystemStatus {\n',
            '        NetworkIndicator {}\n\n'
            '        BluetoothIndicator {}\n\n'
            '        SystemStatus {\n'
        )
    clock_marker = '        Clock {}'
    if clock_marker in bar_text:
        bar_text = bar_text.replace(clock_marker, '')
        closing = bar_text.rfind('\n}')
        if closing < 0:
            raise RuntimeError(f'Could not locate the end of {bar_path}')
        bar_text = (
            bar_text[:closing]
            + '\n\n    Clock {\n'
              '        barWindow: root\n'
              '        anchors.horizontalCenter: parent.horizontalCenter\n'
              '        anchors.verticalCenter: parent.verticalCenter\n'
              '    }'
            + bar_text[closing:]
        )
    elif 'anchors.horizontalCenter: parent.horizontalCenter' not in bar_text:
        raise RuntimeError(f'Could not find the upstream clock slot in {bar_path}')
    bar_text = bar_text.replace(
        '        anchors.top: parent.top',
        '        anchors.verticalCenter: parent.verticalCenter'
    )
    bar_text = bar_text.replace(
        '    Clock {\n        anchors.horizontalCenter:',
        '    Clock {\n        barWindow: root\n        anchors.horizontalCenter:'
    )
    bar_text = bar_text.replace(
        '\n\n\n    }\n\n    Clock {',
        '\n    }\n\n    Clock {'
    )
    write(bar_path, bar_text)
    for name in (
        'KeybindsPopup.qml', 'TvMode.qml', 'TvModeButton.qml', 'Clock.qml',
        'SystemStatus.qml', 'Workspaces.qml', 'Audio.qml',
        'NetworkIndicator.qml', 'BluetoothIndicator.qml',
    ):
        write(repo / 'quickshell' / name, (root / 'assets/quickshell' / name).read_text())

    config_dir = home / '.config/hypr'
    module_path = config_dir / 'soltros.lua'
    theme = '''-- Hyprland desktop settings managed by arch-post-installer.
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
  misc = { disable_hyprland_logo = true, force_default_wallpaper = 0 },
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
'''
    write(module_path, theme)

    main_config = config_dir / 'hyprland.lua'
    bootstrap = '-- Hyprland Lua config; desktop settings are in soltros.lua.\nrequire("soltros")\n'
    if main_config.is_file():
        current = main_config.read_text()
        has_module = 'require("soltros")' in current or "require('soltros')" in current
        if has_module and any(marker in current for marker in ('hl.bind(', 'hl.on(', 'hl.config(')):
            # The managed settings live in soltros.lua. Keeping another copy
            # in the entrypoint registers every bind and autostart twice.
            write(main_config, bootstrap)
        elif not has_module:
            write(main_config, current.rstrip() + '\n\nrequire("soltros")\n')
    else:
        write(main_config, bootstrap)

    write(config_dir / 'hypridle.conf', '''general {
    lock_cmd = pidof hyprlock || hyprlock
    inhibit_sleep = 3
    before_sleep_cmd = loginctl lock-session
    after_sleep_cmd = hyprctl dispatch dpms on
}

listener {
    timeout = 600
    on-timeout = loginctl lock-session
}

listener {
    timeout = 900
    on-timeout = hyprctl dispatch dpms off
    on-resume = hyprctl dispatch dpms on
}
''')

    wallpaper = home / 'Pictures/gta_vi_wallpaper.png'
    wallpaper_line = f'    path = {wallpaper}\n' if wallpaper.is_file() else ''
    write(config_dir / 'hyprlock.conf', f'''general {{
    hide_cursor = true
}}

background {{
    monitor =
{wallpaper_line}    color = rgb(1e1e2e)
    blur_passes = 3
    blur_size = 8
    brightness = 0.72
}}

label {{
    monitor =
    text = $TIME
    color = rgb(cdd6f4)
    font_size = 72
    font_family = Inter
    position = 0, 130
    halign = center
    valign = center
}}

label {{
    monitor =
    text = cmd[update:60000] date +'%A, %B %d'
    color = rgb(a6adc8)
    font_size = 18
    font_family = Inter
    position = 0, 48
    halign = center
    valign = center
}}

input-field {{
    monitor =
    size = 340, 58
    outline_thickness = 2
    rounding = 8
    dots_size = 0.25
    dots_spacing = 0.2
    dots_center = true
    outer_color = rgb(cba6f7)
    inner_color = rgb(313244)
    font_color = rgb(cdd6f4)
    check_color = rgb(a6e3a1)
    fail_color = rgb(f38ba8)
    capslock_color = rgb(f9e2af)
    fade_on_empty = false
    placeholder_text = Password
    fail_text = $FAIL
    font_family = Inter
    position = 0, -78
    halign = center
    valign = center
}}
''')


def install(root, home):
    if os.geteuid() == 0:
        raise RuntimeError('User settings must run without root privileges')
    stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    backup = home / '.local/state/arch-post-installer/backups' / stamp

    def write(path, text):
        path = Path(path)
        if path.is_file() and path.read_text() == text:
            return
        if path.exists() or path.is_symlink():
            dest = backup / path.relative_to(home)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(path, dest, follow_symlinks=True)
        path.parent.mkdir(parents=True, exist_ok=True)
        temp = path.with_name(path.name + '.soltros-tmp')
        temp.write_text(text)
        temp.replace(path)

    configure_shell(root, home)
    for source in (root / 'assets/user').rglob('*'):
        if source.is_file():
            text = source.read_text().replace('${HOME}', str(home))
            write(home / source.relative_to(root / 'assets/user'), text)

    base = home / '.local/share/arch-post-installer'
    subprocess.run([
        'python3', str(base / 'fresh/configure.py'), str(home),
        str(base / 'fresh/catppuccin-mocha.json')
    ], check=True)

    write(home / '.config/gtk-3.0/settings.ini', '''[Settings]
gtk-theme-name=catppuccin-mocha-blue-standard
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Inter 9
gtk-cursor-theme-name=catppuccin-mocha-dark-cursors
gtk-cursor-theme-size=24
gtk-application-prefer-dark-theme=1
''')
    write(home / '.config/gtk-4.0/settings.ini', '''[Settings]
gtk-theme-name=catppuccin-mocha-blue-standard
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Inter 9
gtk-cursor-theme-name=catppuccin-mocha-dark-cursors
gtk-cursor-theme-size=24
gtk-application-prefer-dark-theme=1
''')
    thunar_config = home / '.config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml'
    if thunar_config.is_file():
        thunar_text = thunar_config.read_text()
        thunar_text = thunar_text.replace(
            '<property name="last-window-maximized" type="bool" value="true"/>',
            '<property name="last-window-maximized" type="bool" value="false"/>'
        )
        write(thunar_config, thunar_text)
    else:
        write(thunar_config, '''<?xml version="1.0" encoding="UTF-8"?>
<channel name="thunar" version="1.0">
  <property name="last-window-maximized" type="bool" value="false"/>
</channel>
''')
    for version in ('qt5ct', 'qt6ct'):
        write(home / f'.config/{version}/{version}.conf', '''[Appearance]
custom_palette=false
icon_theme=Papirus-Dark
standard_dialogs=xdgdesktopportal
style=kvantum
''')
    write(home / '.config/Kvantum/kvantum.kvconfig', '''[General]
theme=catppuccin-mocha-blue
''')
    kdeglobals = home / '.config/kdeglobals'
    if kdeglobals.is_file():
        current = kdeglobals.read_text()
        current = current.replace('widgetStyle=Union', 'widgetStyle=kvantum')
        if current != kdeglobals.read_text():
            write(kdeglobals, current)
    for schema, key, value in (
        ('org.gnome.desktop.interface', 'gtk-theme', 'catppuccin-mocha-blue-standard'),
        ('org.gnome.desktop.interface', 'icon-theme', 'Papirus-Dark'),
        ('org.gnome.desktop.interface', 'color-scheme', 'prefer-dark'),
    ):
        subprocess.run(['gsettings', 'set', schema, key, value], check=False)
    write(home / '.config/fuzzel/fuzzel.ini', '''[main]
font=Hack Nerd Font Mono:size=11
terminal=kitty -e
icon-theme=Papirus-Dark
prompt="❯  "
layer=overlay

[colors]
background=1e1e2eff
text=cdd6f4ff
match=f38ba8ff
selection=313244ff
selection-text=cdd6f4ff
selection-match=f38ba8ff
border=cba6f7ff

[border]
width=2
radius=8
''')

    service_wants = home / '.config/systemd/user/default.target.wants'
    service_wants.mkdir(parents=True, exist_ok=True)
    ydotool = service_wants / 'ydotool.service'
    if not ydotool.exists() and not ydotool.is_symlink():
        ydotool.symlink_to('/usr/lib/systemd/user/ydotool.service')
    gnupg = home / '.gnupg'
    gnupg.mkdir(mode=0o700, exist_ok=True)
    agent_conf = gnupg / 'gpg-agent.conf'
    agent = agent_conf.read_text() if agent_conf.exists() else ''
    if 'enable-ssh-support' not in agent.splitlines():
        write(agent_conf, agent.rstrip() + '\nenable-ssh-support\n')
    write(home / '.config/fontconfig/conf.d/60-soltros.conf', '''<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
 <alias><family>sans-serif</family><prefer><family>Inter</family><family>Noto Sans</family><family>DejaVu Sans</family></prefer></alias>
 <alias><family>serif</family><prefer><family>Noto Serif</family><family>DejaVu Serif</family></prefer></alias>
 <alias><family>monospace</family><prefer><family>Roboto Mono</family><family>Symbols Nerd Font</family><family>DejaVu Sans Mono</family></prefer></alias>
 <match target="pattern"><edit name="rgba" mode="assign"><const>rgb</const></edit><edit name="hintstyle" mode="assign"><const>hintslight</const></edit></match>
</fontconfig>
''')
    install_hyprshell(root, home, write)
    subprocess.run(['xdg-mime', 'default', 'thunar.desktop', 'inode/directory'], check=False)
    subprocess.run(['xdg-mime', 'default', 'thunar.desktop', 'application/x-directory'], check=False)
    subprocess.run(['fc-cache', '-f'], check=True)
    print('Hyprland, Hyprshell, GTK, Thunar, Kitty, and user settings installed. Backups:', backup)


if __name__ == '__main__':
    install(Path(sys.argv[1]).resolve(), Path.home())
