function fish_prompt
    set -l last_status $status
    set -l pwd_str (prompt_pwd -D 2)
    set -l branch (git branch --show-current 2>/dev/null)
    set -l ahead ""
    set -l dirty ""

    if test -n "$branch"
        set -l ahead_cnt (git rev-list --count '@{u}..HEAD' 2>/dev/null)
        if test -n "$ahead_cnt"; and test "$ahead_cnt" -gt 0
            set ahead " ↑$ahead_cnt"
        end
        if test -n (git status --porcelain 2>/dev/null | head -n 1)
            set dirty " ●"
        end
    end

    # Right-aligned timestamp (or duration if >= 2s)
    set -l right_str (date +%H:%M:%S)
    if test -n "$CMD_DURATION"; and test "$CMD_DURATION" -ge 2000
        set -l secs (math -s1 "$CMD_DURATION / 1000")
        set right_str "$secs""s"
    end

    # Compute plain left length for right-alignment on line 1
    set -l left_plain "$pwd_str"
    if test -n "$branch"
        set left_plain "$left_plain on $branch$ahead$dirty"
    end
    set -l left_len (string length -- "$left_plain")
    set -l right_len (string length -- "$right_str")
    set -l pad (math "$COLUMNS - $left_len - $right_len")

    # Blank line between commands
    echo

    # Line 1: path + git + right-aligned timestamp/duration
    set_color 86b5a8; echo -n "$pwd_str"
    if test -n "$branch"
        set_color 5a5750; echo -n " on "
        set_color 93abd4; echo -n "$branch"
        if test -n "$ahead"
            set_color 858076; echo -n "$ahead"
        end
        if test -n "$dirty"
            set_color dcc07f; echo -n "$dirty"
        end
    end
    if test "$pad" -gt 1
        set_color 5a5750
        echo -n (string repeat -n $pad " ")"$right_str"
    end
    echo

    # Line 2: verdigris lambda
    set_color 86b5a8; echo -n "λ "
    set_color normal
end
