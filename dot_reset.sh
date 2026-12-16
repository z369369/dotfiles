#!/usr/bin/env bash
# @DESC: stow force reset
# @TAGS: 
# @USAGE: dot_reset.sh
#!/bin/bash
set -euo pipefail
cd ~/.dot

#---------------------
rm -rf /home/lwh/.local/bin
ln -s /home/lwh/.dot/local/bin /home/lwh/.local/bin
#---------------------

sudo apt install -y stow rsync xfce4-docklike-plugin xfce4-mount-plugin

ts="$(date +%F-%H%M%S)"

declare -A targets=(
  [bash]="$HOME"
  [config]="$HOME/.config"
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

  # remain lastest 5
  ls -d "bak_${pkg}-"* | head -n -5 | xargs -r rm -rf
}

trap 'pkill -CONT -x xfconfd || true' EXIT
pkill -STOP -x xfconfd || true

for pkg in "${!targets[@]}"; do
  force_link "$pkg" "${targets[$pkg]}"
done

pkill -9 -x xfconfd || true
echo "END. XFCE need REBOOT! "