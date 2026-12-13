#!/usr/bin/env bash
# @DESC: stow force
# @TAGS: 
# @USAGE: stow_force_link.sh
#!/bin/bash
set -euo pipefail
cd ~/.dot

sudo apt install -y stow rsync xfce4-docklike-plugin xfce4-mount-plugin

ts="$(date +%F-%H%M%S)"

declare -A targets=(
  [bash]="$HOME"
  [config]="$HOME/.config"
  [local_bin]="$HOME/.local/bin"
  [local_share]="$HOME/.local/share"
)

force_link() {
  local pkg="$1" target="$2"
  local bak="bak_${pkg}-${ts}"

  mkdir -p "$target"
  cp -a "$pkg" "$bak"

  stow -t "$target" -D "$pkg"
  stow -t "$target" --adopt "$bak"
  stow -t "$target" -D "$bak"
  stow -t "$target" "$pkg"

  # 최근 백업 5개만 유지
  ls -d "bak_${pkg}-"* | head -n -5 | xargs -r rm -rf
}

trap 'pkill -CONT -x xfconfd || true' EXIT
pkill -STOP -x xfconfd || true

for pkg in "${!targets[@]}"; do
  force_link "$pkg" "${targets[$pkg]}"
done

pkill -9 -x xfconfd || true
echo "END. Safe XFCE need REBOOT! "