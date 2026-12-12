#!/usr/bin/env bash
# @DESC: stow force
# @TAGS: 
# @USAGE: stow_force_link.sh

stow_force_link() {
  local pkg="${1:?usage: stow_force_link <package> [target]}"
  local target="${2:-$HOME}"
  local stow_dir="${STOW_DIR:-$HOME/.dot}"
  local backup_dir="$HOME/.dot_backup/$(date +%Y%m%d_%H%M%S)"
  local out relpath
  local -a conflicts

  # if crash || true
  out=$(stow -n -R -d "$stow_dir" -t "$target" "$pkg" 2>&1) || true

  # 2.3.x, 2.4.x ver all
  mapfile -t conflicts < <(sed -nE \
    -e 's/ since neither a link nor a directory.*$//' \
    -e 's/^ *\* cannot stow .* over existing (directory |non-directory )?target (.*)$/\2/p' \
    -e 's/^ *\* existing target is (not owned by stow|neither a link nor a directory): (.*)$/\2/p' \
    <<<"$out")

  for relpath in "${conflicts[@]}"; do
    mkdir -p "$backup_dir/$(dirname "$relpath")" || return
    mv -- "$target/$relpath" "$backup_dir/$relpath" || return
    echo "backup: $target/$relpath -> $backup_dir/$relpath"
  done

  stow -R -v -d "$stow_dir" -t "$target" "$pkg"
}
sudo apt install xfce4-docklike-plugin xfce4-mount-plugin
echo "------------------------------------------"
for i in 1 2; do
    echo "=== 실행 $i / 2 ==="
	xfce4-panel --quit
	pkill xfconfd

	rm -rfv /home/lwh/Templates
	rm -rfv /home/lwh/.config/xfce4
	sleep 2
done
echo "------------------------------------------"


pgrep -a -f "xfce4-panel|xfconfd"

cd /home/lwh/.dot
pwd 
stow_force_link bash

sleep 2

stow -t ~ bash