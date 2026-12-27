#!/bin/sh
# Build the preset before linking anything. Never edit the caller's live config.
set -eu
command -v starship >/dev/null || {
	echo 'Install Starship before running install.sh.' >&2
	exit 1
}

export STARSHIP_CONFIG="$1"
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
