#!/bin/sh
# Build the preset before linking anything. Never edit the caller's live config.
set -eu
command -v starship >/dev/null || {
	echo 'Install Starship before running install.sh.' >&2
	exit 1
}

root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd -P)
work=$(mktemp -d "$root/.starship.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
export STARSHIP_CONFIG="$work/starship.toml"

starship preset nerd-font-symbols -o "$STARSHIP_CONFIG"
starship config palette catppuccin_mocha
starship config directory.truncation_length 4
starship config directory.style 'bold lavender'
starship config git_branch.style 'bold mauve'
starship config git_metrics.disabled false
starship config battery.display '[{ threshold = 30 }]'
starship config character.success_symbol '[❯](green)'
starship config character.error_symbol '[✗](red)'
starship config character.vimcmd_symbol '[❮](subtext1)'

# Pin the palette so a first install always produces the same colors.
rev=5906cc369dd8207e063c0e6e2d27bd0c0b567cb8
expected=712699ad27db93deddda4577ab9753f76e0c82652e63c7982085343c8ca01f9c
url="https://raw.githubusercontent.com/catppuccin/starship/$rev/themes/mocha.toml"
if ! curl -q -fsS --retry 2 --max-time 30 "$url" >"$work/mocha.toml"; then
	echo 'Could not download Catppuccin Mocha. Check your connection and rerun install.sh.' >&2
	exit 1
fi
if command -v sha256sum >/dev/null; then
	sum=$(sha256sum <"$work/mocha.toml")
else
	sum=$(shasum -a 256 <"$work/mocha.toml")
fi
if [ "${sum%% *}" != "$expected" ]; then
	echo 'Unexpected checksum for the Catppuccin Mocha palette.' >&2
	exit 1
fi

printf '\n' >>"$STARSHIP_CONFIG"
cat "$work/mocha.toml" >>"$STARSHIP_CONFIG"
mv -n "$STARSHIP_CONFIG" "$1"
