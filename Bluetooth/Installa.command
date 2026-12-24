#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
name=local.surface.preferub500
bin=/Library/PrivilegedHelperTools/$name
plist=/Library/LaunchDaemons/$name.plist
src=prefer
check=false
for option in "$@"; do
  case "$option" in
    --build) src=prefer-build ;;
    --check) check=true ;;
    *) echo "Uso: bash Installa.command [--build] [--check]" >&2; exit 2 ;;
  esac
done
test -x "$src"
plutil -lint "$name.plist"
test "$(plutil -extract ProgramArguments.0 raw "$name.plist")" = "$bin"
test "$(plutil -extract Label raw "$name.plist")" = "$name"
if [[ $check == true ]]; then
  "./$src" --check
  exit
fi
if [[ -e "$bin" || -e "$plist" ]] || launchctl print "system/$name" >/dev/null 2>&1; then
  echo "Servizio già presente. Nessuna modifica."
  exit 1
fi
sudo -v
sudo mkdir -p /Library/PrivilegedHelperTools
sudo install -o root -g wheel -m 755 "$src" "$bin"
sudo install -o root -g wheel -m 644 "$name.plist" "$plist"
sudo launchctl bootstrap system "$plist"
echo "Servizio registrato. Controlla lo stato come indicato nel README."
