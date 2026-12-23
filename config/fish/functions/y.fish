function y --wraps yazi
    set -l tmp (mktemp); or return
    command yazi $argv --cwd-file="$tmp"
    set -l cwd (string collect <"$tmp")
    rm -f -- "$tmp"
    if test -n "$cwd"; and test "$cwd" != "$PWD"
        builtin cd -- "$cwd"
    end
end
