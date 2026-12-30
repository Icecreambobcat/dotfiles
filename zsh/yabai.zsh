yabai_upgrade() {
    emulate -L zsh
    setopt err_return pipe_fail

    local formula=christian-sc26/formulae/yabai
    local binary=/opt/homebrew/bin/yabai tcc=/opt/homebrew/bin/tccutil
    local db="/Library/Application Support/com.apple.TCC/TCC.db"
    local old_binary new_binary digest service rc=0

    old_binary=$(realpath "$binary")
    sudo -v
    "$binary" --stop-service
    "$binary" --uninstall-service
    sudo "$binary" --uninstall-sa

    brew unpin "$formula"
    brew reinstall "$formula" || rc=$?
    brew pin "$formula"
    if (( rc )); then
        "$binary" --start-service
        return "$rc"
    fi

    new_binary=$(realpath "$binary")
    digest=$(shasum -a 256 "$binary")
    print -r -- "$(whoami) ALL=(root) NOPASSWD: sha256:${digest%% *} $binary --load-sa" |
        sudo tee /private/etc/sudoers.d/yabai >/dev/null

    # tccutil can exit 1 after committing. Check each grant before continuing.
    for service in kTCCServiceAccessibility kTCCServiceScreenCapture; do
        if [[ $old_binary != "$new_binary" ]]; then
            sudo "$tcc" -s "$service" -r "$old_binary" || [[ $? == 1 ]]
        fi
        sudo "$tcc" -s "$service" -r "$new_binary" -i "$new_binary" -e "$new_binary" || [[ $? == 1 ]]
        [[ $(sudo sqlite3 -readonly "$db" "SELECT count(*) FROM access
            WHERE service='$service' AND client_type=1 AND client='$new_binary'
            AND auth_value=2 AND csreq IS NULL;") == 1 ]]
    done

    launchctl stop com.apple.tccd || true
    sudo launchctl kickstart -k system/com.apple.tccd.system

    sudo "$binary" --load-sa
    "$binary" --start-service
    "$binary" --version
}
