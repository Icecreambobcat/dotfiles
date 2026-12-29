# Homebrew ranks all HEAD builds equally, so brew pin can select an older keg.
_sketchybar_align_pin() {
    emulate -L zsh
    setopt extended_glob

    local pin="/opt/homebrew/var/homebrew/pinned/sketchybar" keg
    keg="$(realpath /opt/homebrew/opt/sketchybar)" || return 1
    [[ -L "$pin" && "$keg" == /opt/homebrew/Cellar/sketchybar/HEAD-[0-9a-f]## &&
       "$keg/bin/sketchybar" -ef /opt/homebrew/bin/sketchybar ]] || return 1
    [[ "$pin" -ef "$keg" ]] && return 0

    /bin/ln -sfn "../../../Cellar/sketchybar/${keg:t}" "$pin" || return 1
    [[ "$pin" -ef "$keg" ]]
}

# Upgrade the Homebrew HEAD build without resetting an existing grant.
sketchybar_upgrade() {
    emulate -L zsh
    setopt err_return pipe_fail extended_glob

    local formula="felixkratz/formulae/sketchybar"
    local binary="/opt/homebrew/bin/sketchybar"
    local tcc="/opt/homebrew/bin/tccutil"
    local db="/Library/Application Support/com.apple.TCC/TCC.db"
    local count="SELECT count(*) FROM access WHERE service='kTCCServiceAccessibility' AND client_type=1"
    local old_binary new_binary granted

    old_binary="$(realpath "$binary")" || return 1
    [[ "$old_binary" == /opt/homebrew/Cellar/sketchybar/HEAD-[0-9a-f]##/bin/sketchybar ]] || return 1
    sudo -v || return 1
    local upgrade_rc=0 pin_rc=0
    brew unpin "$formula" || return 1
    {
        HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1 \
            brew upgrade --fetch-HEAD "$formula" || upgrade_rc=$?
    } always {
        brew pin "$formula" && _sketchybar_align_pin || pin_rc=$?
    }
    if (( pin_rc != 0 )); then
        print -u2 "Failed to pin $formula to the active HEAD build"
        return "$pin_rc"
    fi
    (( upgrade_rc == 0 )) || return "$upgrade_rc"

    new_binary="$(realpath "$binary")" || return 1
    [[ "$new_binary" == /opt/homebrew/Cellar/sketchybar/HEAD-[0-9a-f]##/bin/sketchybar ]] || return 1
    granted="$count AND client='$new_binary' AND auth_value=2 AND indirect_object_identifier='UNUSED';"
    if [[ "$(sudo sqlite3 -readonly "$db" "$granted")" != 1 ]]; then
        # tccutil can exit 1 after committing. Check the actual row.
        sudo "$tcc" -i "$new_binary" -e "$new_binary" || [[ $? == 1 ]] || return 1
        [[ "$(sudo sqlite3 -readonly "$db" "$granted")" == 1 ]] || {
            print -u2 "Accessibility grant not verified for $new_binary"
            return 1
        }
    fi

    brew services restart "$formula" || return 1
    local attempt
    for attempt in {1..30}; do
        "$new_binary" --query bar >/dev/null 2>&1 && break
        sleep 0.2
    done
    "$new_binary" --query bar >/dev/null || return 1

    if [[ "$old_binary" != "$new_binary" ]]; then
        sudo "$tcc" -r "$old_binary" || [[ $? == 1 ]] || return 1
        [[ "$(sudo sqlite3 -readonly "$db" "$count AND client='$old_binary';")" == 0 ]] || {
            print -u2 "Old grant still present: $old_binary"
            return 1
        }
    fi
    print -r -- "$new_binary"
    "$new_binary" --version
}
