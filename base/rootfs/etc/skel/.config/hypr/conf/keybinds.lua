local has_uwsm = os.execute("uwsm check is-active >/dev/null 2>&1") == 0
local function app(cmd)
  return has_uwsm and ("uwsm app -- " .. cmd) or cmd
end

local terminal    = app("kitty")
local fileManager = app("thunar")
local menu        = app("fuzzel")
local browser     = app("flatpak run app.zen_browser.zen")

local mainMod     = "SUPER"

hl.bind(mainMod .. " + Return",    hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + Q",         hl.dsp.window.close())
-- hl.bind(mainMod .. " + M",         hl.dsp.exit())
hl.bind(mainMod .. " + E",         hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + Space",     hl.dsp.exec_cmd("quickshell ipc -p \"$HOME/.config/hypr/quickshell/shell.qml\" call launcher toggle"))  -- AppLauncher
hl.bind(mainMod .. " + V",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + J",         hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen({ mode = 0 }))
hl.bind(mainMod .. " + Prior",     hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd("quickshell ipc -p \"$HOME/.config/hypr/quickshell/shell.qml\" call notifications toggle"))  -- Notifications Center
hl.bind(mainMod .. " + L",         hl.dsp.exec_cmd("quickshell ipc -p \"$HOME/.config/hypr/quickshell/shell.qml\" call lock lock"))    -- lockscreen
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("uwsm app -- ~/.config/hypr/scripts/screenshot-area.sh"))                           -- ScreenShot

-- Déplacer le focus
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))


-- Workspaces 1 à 10
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Workspace précédent / suivant (CTRL + SUPER + Gauche / Droite)
hl.bind("CTRL + " .. mainMod .. " + left",  hl.dsp.focus({ workspace = "r-1" }))
hl.bind("CTRL + " .. mainMod .. " + right", hl.dsp.focus({ workspace = "r+1" }))

-- Déplacer / redimensionner à la souris
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("ALT + Tab",         hl.dsp.exec_cmd("/home/raphael/.local/bin/snappy-switcher next --mod alt"))
hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd("/home/raphael/.local/bin/snappy-switcher prev --mod alt"))

-- Ouvrir/fermer le menu Thème & Disposition Quickshell
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("quickshell ipc -p \"$HOME/.config/hypr/quickshell/shell.qml\" call themePicker toggle"))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("~/.config/hypr/scripts/qs-toggle-ctrl.sh"))

-- Contrôle du volume (PipeWire / WirePlumber)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(app("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 && wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+")))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(app("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 && wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")))
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd(app("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")))
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd(app("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")))

-- Touches multimédia (playerctl)
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd(app("playerctl play-pause")))
hl.bind("XF86AudioPause",       hl.dsp.exec_cmd(app("playerctl pause")))
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd(app("playerctl next")))
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd(app("playerctl previous")))
hl.bind("XF86AudioStop",        hl.dsp.exec_cmd(app("playerctl stop")))
