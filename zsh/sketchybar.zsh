_sketchybar_binary() {
    local file
    file=$(realpath /opt/homebrew/bin/sketchybar) || return 1
    [[ $file =~ '^/opt/homebrew/Cellar/sketchybar/HEAD-[0-9a-f]+/bin/sketchybar$' ]] && print -r -- "$file"
}

sketchybar_upgrade() {
    emulate -L zsh
    setopt err_return

    local formula=felixkratz/formulae/sketchybar
    local pin=/opt/homebrew/var/homebrew/pinned/sketchybar
    local tcc=/opt/homebrew/bin/tccutil
    local db="/Library/Application Support/com.apple.TCC/TCC.db"
    local ax=kTCCServiceAccessibility screen=kTCCServiceScreenCapture
    local old_binary new_binary keg service enabled retries=30 rc=0 pin_rc=0

    old_binary=$(_sketchybar_binary)
    sudo -v
    brew unpin "$formula"
    {
        HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1 \
            brew upgrade --fetch-HEAD "$formula" || rc=$?
    } always {
        brew pin "$formula" || pin_rc=$?
    }
    (( pin_rc == 0 )) || return "$pin_rc"

    # Homebrew can pin an older HEAD keg. Use the active binary's keg instead.
    new_binary=$(_sketchybar_binary)
    keg=${new_binary:h:h}
    [[ -L $pin && $keg -ef /opt/homebrew/opt/sketchybar ]]
    [[ $pin -ef $keg ]] || /bin/ln -sfn "../../../Cellar/sketchybar/${keg:t}" "$pin"
    (( rc == 0 )) || return "$rc"

    local rows="FROM access WHERE client_type=1 AND service IN ('$ax', '$screen')"
    local grants="SELECT service $rows AND client='$new_binary' AND auth_value=2
        AND indirect_object_identifier='UNUSED' GROUP BY service HAVING count(*)=1"
    enabled=$(sudo sqlite3 -readonly "$db" "$grants")
    for service in "$ax" "$screen"; do
        [[ $enabled == *"$service"* ]] && continue
        # tccutil can exit 1 after committing. Verify the grant instead.
        sudo "$tcc" -s "$service" -i "$new_binary" -e "$new_binary" || [[ $? == 1 ]]
        enabled=$(sudo sqlite3 -readonly "$db" "$grants")
        [[ $enabled == *"$service"* ]] || {
            print -u2 "$service grant not verified for $new_binary"
            return 1
        }
    done

    brew services restart "$formula"
    until "$new_binary" --query bar >/dev/null 2>&1; do
        (( retries-- > 0 )) || { print -u2 "SketchyBar did not respond"; return 1; }
        sleep 0.2
    done

    if [[ $old_binary != "$new_binary" ]]; then
        for service in "$ax" "$screen"; do
            sudo "$tcc" -s "$service" -r "$old_binary" || [[ $? == 1 ]]
        done
        [[ $(sudo sqlite3 -readonly "$db" "SELECT count(*) $rows AND client='$old_binary';") == 0 ]] || {
            print -u2 "Old grants still present: $old_binary"
            return 1
        }
    fi
    print -r -- "$new_binary"
    "$new_binary" --version
}
