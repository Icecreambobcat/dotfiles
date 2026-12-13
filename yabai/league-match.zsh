#!/bin/zsh
# Invoked by yabai. The owned Space and the current binding can differ.
set -eu
export PATH="/opt/homebrew/bin:$PATH"
ym() { yabai -m "$@"; }
state="$HOME/.cache/yabai-league-match"
handler='/bin/zsh "$HOME/.config/yabai/league-match.zsh"'
game='^League Of Legends$'
is_game() {
  [[ "$1" == <-> && "$(ps -p "$1" -o comm=)" == */Game/League[oO]fLegends.app/Contents/MacOS/LeagueofLegends ]]
}
focus_game() {
  is_game "$pid" || return 0
  [[ "$(ym query --spaces --space | jq -r .id)" == "$bound" ]] || return 0
  osascript -l JavaScript -e 'ObjC.import("AppKit")
    function run(argv) {
      if (argv[1] === "desktop" && ObjC.unwrap($.NSWorkspace.sharedWorkspace.frontmostApplication.executableURL.lastPathComponent) !== "Finder") return
      const app = $.NSRunningApplication.runningApplicationWithProcessIdentifier(Number(argv[0]))
      if (app && ObjC.unwrap(app.executableURL.lastPathComponent) === "LeagueofLegends" && !app.active)
        app.activateWithOptions(0)
    }' "$pid" "${1:-normal}"
}
save() {
  print -r -- "$pid $bound $owned" > "$state.$$"
  mv -f "$state.$$" "$state"
}
on_space() {
  ym signal --add label=league-match-desktop event=application_activated app='^Finder$' action="$handler desktop"
  for event in window_destroyed window_minimized; do
    ym signal --add label="league-match-$event" event="$event" action="$handler desktop"
  done
  ym signal --add label=league-match-return event=space_changed action="$handler return \$YABAI_SPACE_ID"
}
load_match() {
  [[ -f "$state" ]] || return 1
  read -r pid bound owned < "$state"
  [[ $pid == <-> && $bound == <-> && $owned == <-> ]]
}
umask 077
case "$1" in
  install)
    for pair in application_launched:start application_activated:bind application_terminated:end; do
      ym signal --add label="league-match-${pair#*:}" event="${pair%:*}" app="$game" action="$handler ${pair#*:} \$YABAI_PROCESS_ID"
    done
    if load_match && is_game "$pid"; then on_space; fi
    ;;
  start|adopt)
    is_game "$2" || exit 0
    mkdir -p "$HOME/.cache"
    if load_match && [[ $pid == "$2" ]]; then on_space; exit 0; fi
    pid=$2
    owned=0
    if [[ $1 == adopt ]]; then
      bound=$(ym query --spaces | jq -er --argjson w "$3" '.[]|select(.windows|index($w))|.id')
      [[ "$(ym query --windows --window "$3" | jq -r .pid)" == "$pid" ]] || exit 1
    else
      before=$(ym query --spaces | jq -c 'map(.id)')
      ym space --create
      read -r bound idx <<< "$(ym query --spaces | jq -er --argjson old "$before" '
        map(select(.id as $id | ($old|index($id))==null)) |
        select(length==1 and .[0].label=="" and .[0].windows==[]) |
        .[0] | "\(.id) \(.index)"')"
      [[ $bound == <-> && $idx == <-> ]] || exit 1
      owned=$bound
      ym space "$idx" --label "league-match-$pid"
    fi
    save
    on_space
    if [[ $1 == start ]]; then
      ym space --focus "league-match-$pid"
      # A window may already exist by the time the launch signal runs.
      wid=$(ym query --windows | jq -r --argjson p "$pid" 'first(.[]|select(.pid==$p and .frame.h>100)|.id) // empty')
      if [[ -n $wid ]]; then
        ym window "$wid" --space "league-match-$pid" 2>/dev/null || :
      fi
      focus_game
    fi
    ;;
  desktop)
    load_match || exit 0
    ym query --spaces --space | jq -e --argjson id "$bound" '.id==$id' >/dev/null || exit 0
    ym query --windows --space | jq -e 'any(.[]; ."has-focus" and ."is-visible") | not' >/dev/null || exit 0
    focus_game desktop
    ;;
  return)
    load_match && [[ $2 == "$bound" ]] || exit 0
    focus_game
    ;;
  bind)
    load_match && [[ $2 == "$pid" ]] && is_game "$pid" || exit 0
    current=$(ym query --spaces --space | jq -er .id)
    [[ $current != "$bound" ]] || exit 0
    [[ "$(osascript -l JavaScript -e 'ObjC.import("AppKit"); $.NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier')" == "$pid" ]] || exit 0
    bound=$current
    save
    ;;
  end)
    load_match && [[ $2 == "$pid" ]] || exit 0
    rm -f "$state"
    for suffix in return desktop window_destroyed window_minimized; do
      ym signal --remove "league-match-$suffix" 2>/dev/null || :
    done
    # Focus the matchmaking client before Space removal can renumber Spaces.
    client_info=$(ym query --windows | jq -er '
      first(.[] | select(.app=="League of Legends" and .subrole=="AXStandardWindow" and .space>0)
        | "\(.id) \(.pid) \(.space)") // empty') || client_info=""
    if [[ -n $client_info ]]; then
      read -r client ui dest <<< "$client_info"
      if [[ "$(ps -p "$ui" -o comm=)" == */MacOS/LeagueClientUx ]]; then
        ym space --focus "$dest" 2>/dev/null || :
        ym window "$client" --deminimize 2>/dev/null || :
        osascript -l JavaScript -e 'ObjC.import("AppKit")
          function run(argv) {
            const app = $.NSRunningApplication.runningApplicationWithProcessIdentifier(Number(argv[0]))
            if (app.hidden) app.unhide
            app.activateWithOptions(0)
          }' "$ui" || :
        ym window --focus "$client" || :
      fi
    fi
    [[ $owned != 0 ]] || exit 0
    label="league-match-$pid"
    info=$(ym query --spaces --space "$label") || exit 0
    [[ "$(jq -r .id <<< "$info")" == "$owned" ]] || exit 0
    # Let Space removal relocate scratchpads. Unknown windows block removal.
    pads=$(ym query --windows | jq -ce '[.[] | select((.scratchpad // "") != "") | .id]')
    if ym query --spaces --space "$label" | jq -e --argjson id "$owned" --argjson pads "$pads" '
      .id==$id and (.windows - $pads)==[] and ."is-native-fullscreen"==false' >/dev/null; then
      ym space --destroy "$label"
    else
      ym space "$label" --label ""
    fi
    ;;
esac
