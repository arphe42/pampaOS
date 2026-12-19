local has_uwsm = os.execute("uwsm check is-active >/dev/null 2>&1") == 0
local function app(cmd)
    return has_uwsm and ("uwsm app -- " .. cmd) or cmd
end

hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("hyprpm reload -n")
    hl.exec_cmd(app("quickshell -p " .. os.getenv("HOME") .. "/.config/hypr/quickshell/shell.qml"))
    hl.exec_cmd("systemctl --user restart app-dev.lizardbyte.app.Sunshine.service")
    hl.exec_cmd(string.format("sleep 1 && quickshell ipc -p '%s' call lock lock", os.getenv("HOME") .. "/.config/hypr/quickshell/shell.qml"))
    hl.exec_cmd(app("hypridle"))
    hl.exec_cmd(app("awww-daemon"))
    hl.exec_cmd(app("/usr/bin/gnome-keyring-daemon --start --components=secrets"))
end)
