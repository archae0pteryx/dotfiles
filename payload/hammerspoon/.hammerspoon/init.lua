require("hs.ipc")
hs.autoLaunch(true)

-- Spoons load straight from their local clones, so edits there take effect on reload.
package.path = package.path .. ";" .. os.getenv("HOME") .. "/Code/killallgit/?.spoon/init.lua"

local hotTerm = hs.loadSpoon("HotTerm")
hotTerm.bundleID = "net.kovidgoyal.kitty"
hotTerm.height = 2 / 3
hotTerm.args = { "--title", "HotTerm", "-o", "remember_window_size=no" }
hotTerm:bindHotkeys({ toggle = { { "cmd", "alt" }, "space" } })
