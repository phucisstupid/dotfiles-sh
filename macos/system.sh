#!/bin/sh
# Optional machine-wide settings for the MacBook Air. Requires administrator access.
set -eu
[ "$(uname -s)" = Darwin ] || exit 1

sudo defaults write /Library/Preferences/com.apple.loginwindow GuestEnabled -bool false
sudo defaults write /Library/Preferences/com.apple.loginwindow DisableConsoleAccess -bool true
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setstealthmode on

services=$(networksetup -listallnetworkservices)
for service in Wi-Fi 'Ethernet Adaptor' 'Thunderbolt Ethernet'; do
	if printf '%s\n' "$services" | grep -Fxq "$service"; then
		sudo networksetup -setdnsservers "$service" 1.1.1.1 1.0.0.1 2606:4700:4700::1111 2606:4700:4700::1001
	fi
done
