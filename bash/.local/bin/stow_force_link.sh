#!/usr/bin/env bash
# @DESC: 시스템 초기화시 stow로 강제 복원
# @TAGS: 
# @USAGE: stow_force_link.sh

stow_force_link() {
  local pkg="${1:?사용법: stow_force_link <패키지> [타깃]}"
  local target="${2:-$HOME}"
  local stow_dir="${STOW_DIR:-$HOME/.dotfiles}"
  local backup_dir="$HOME/.stow_backup/$(date +%Y%m%d_%H%M%S)"
  local out relpath
  local -a conflicts

  # 충돌이 있으면 종료코드가 0이 아니므로 || true
  out=$(stow -n -R -d "$stow_dir" -t "$target" "$pkg" 2>&1) || true

  # 2.3.x, 2.4.x 메시지 모두 처리
  mapfile -t conflicts < <(sed -nE \
    -e 's/ since neither a link nor a directory.*$//' \
    -e 's/^ *\* cannot stow .* over existing (directory |non-directory )?target (.*)$/\2/p' \
    -e 's/^ *\* existing target is (not owned by stow|neither a link nor a directory): (.*)$/\2/p' \
    <<<"$out")

  for relpath in "${conflicts[@]}"; do
    mkdir -p "$backup_dir/$(dirname "$relpath")" || return
    mv -- "$target/$relpath" "$backup_dir/$relpath" || return
    echo "백업: $target/$relpath -> $backup_dir/$relpath"
  done

  stow -R -v -d "$stow_dir" -t "$target" "$pkg"
}


cd /home/lwh/.dotfiles
pwd 
stow_force_link bash