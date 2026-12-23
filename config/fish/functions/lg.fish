function lg --wraps lazygit
    set -lx LAZYGIT_NEW_DIR_FILE (mktemp); or return
    command lazygit $argv
    if test -f "$LAZYGIT_NEW_DIR_FILE"
        set -l cwd (string collect <"$LAZYGIT_NEW_DIR_FILE")
        rm -f -- "$LAZYGIT_NEW_DIR_FILE"
        if test -n "$cwd"; and test "$cwd" != "$PWD"
            builtin cd -- "$cwd"
        end
    end
end
