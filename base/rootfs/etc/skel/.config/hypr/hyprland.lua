local hypr_dir = os.getenv("HOME") .. "/.config/hypr"
package.path = hypr_dir .. "/?.lua;" .. hypr_dir .. "/?/init.lua;" .. package.path

require("conf.monitors")
require("conf.env")
require("conf.autostart")
require("conf.appearance")
require("conf.keybinds")
require("conf.rules")
