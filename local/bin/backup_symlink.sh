#!/bin/bash
# @DESC: DIR의 symbolic link 백업
# @TAGS: 
# @USAGE: backup_symlink.sh

#!/usr/bin/env bash
# 사용법: sudo bash symlink-backup.sh [저장파일]
set -euo pipefail
out="${1:-/home/lwh/.dot/dot_symlink.sh}"

# 검색할 디렉터리 (필요하면 추가/삭제)
dirs=()
for d in /etc /usr /var /boot /opt /srv /root /home; do
  [[ -d $d ]] && dirs+=("$d")
done

# 제외할 경로 (폴더를 적으면 그 아래 전체가 제외됨, 끝에 / 붙이지 않기)
excludes=(
  /bin /lib /lib64 /sbin /etc /usr /var /boot /root /opt /media   
  /initrd.img /initrd.img.old
  /vmlinuz /vmlinuz.old
  /home/lwh/.local
  /home/lwh/.icons
  /home/lwh/.var
)
skip=()
for e in "${excludes[@]}"; do skip+=(-o -path "$e"); done

emit() {
  while IFS= read -r -d '' uid && IFS= read -r -d '' gid &&
        IFS= read -r -d '' path && IFS= read -r -d '' target; do
    printf 'L %s %s %q %q\n' "$uid" "$gid" "$path" "$target"
  done
}
fmt='%U\0%G\0%p\0%l\0'

{
cat <<'EOF'
#!/usr/bin/env bash
# 미리보기:   sudo bash 이파일 [경로]
# 실제 복원:  sudo APPLY=1 bash 이파일 [경로]
# 라이브 USB: sudo ROOT=/mnt APPLY=1 bash 이파일 [경로]
ROOT="${ROOT:-}"; APPLY="${APPLY:-0}"; FILTER="${1:-}"; FILTER="${FILTER%/}"

L() {  # uid gid 링크경로 대상
  [[ -z $FILTER || $3 == "$FILTER" || $3 == "$FILTER"/* ]] || return 0
  local p="$ROOT$3"
  [[ -L $p && $(readlink -- "$p") == "$4" ]] && return 0   # 정상이면 건너뜀
  if [[ -e $p && ! -L $p ]]; then
    echo "[건너뜀] 일반 파일/폴더가 있음: $p" >&2; return 0
  fi
  echo "[복원] $p -> $4"
  [[ $APPLY == 1 ]] || return 0
  mkdir -p -- "$(dirname -- "$p")" &&
  ln -sfnT -- "$4" "$p" &&
  chown -h "$1:$2" -- "$p"
}

EOF
# 최상위 링크
find / -maxdepth 1 -type l ! \( -false "${skip[@]}" \) -printf "$fmt" | emit
# 나머지 링크
find "${dirs[@]}" \( -name .snapshots -o -path /var/lib/docker "${skip[@]}" \) -prune \
  -o -type l -printf "$fmt" | emit
} > "$out"

chmod 700 "$out"
echo "생성: $out ($(grep -c '^L ' "$out")개)"