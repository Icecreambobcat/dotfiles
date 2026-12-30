os.execute([[
  if [ ! -d "$HOME/.local/share/sketchybar_lua/" ]; then
    (
      workdir=$(mktemp -d "${TMPDIR:-/tmp}/sketchybar-sbarlua.XXXXXXXX") || exit 1
      trap 'rm -rf -- "$workdir"' 0
      trap 'exit 129' HUP
      trap 'exit 130' INT
      trap 'exit 143' TERM
      git clone https://github.com/FelixKratz/SbarLua.git "$workdir/source" &&
        cd "$workdir/source" &&
        make install
    )
  fi
]])

package.cpath = package.cpath .. ";" .. os.getenv("HOME") .. "/.local/share/sketchybar_lua/?.so"
sbar = require("sketchybar")

sbar.begin_config()
sbar.hotload(true)
require("bar")
require("default")
require("items")
sbar.end_config()

sbar.event_loop()
