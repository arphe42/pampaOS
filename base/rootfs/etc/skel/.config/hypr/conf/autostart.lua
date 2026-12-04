local ok = os.execute("uwsm check is-active >/dev/null 2>&1")
local has_uwsm = (ok == true or ok == 0)

local function app(cmd)
    return has_uwsm and ("uwsm app -- " .. cmd) or cmd
end

hl.on("hyprland.start", function()
    if not has_uwsm then
        hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    end
    hl.exec_cmd(app("quickshell -p " .. os.getenv("HOME") .. "/.config/hypr/quickshell/shell.qml"))
    hl.exec_cmd(app("hypridle"))
    hl.exec_cmd(app("/usr/bin/gnome-keyring-daemon --start --components=secrets"))
end)
