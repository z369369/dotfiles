#!/usr/bin/env bash
# debupgrade - Debian 다음 버전으로 자동 업그레이드 (mintupgrade 스타일)
#
# 특징
#  - 버전/코드네임 정보를 curl 로 데비안 미러(Release 파일)에서 조회
#  - 어디서(FROM) → 어디로(TO) 올리는지 항상 명시하고 확인
#  - 9→10, 10→11, 11→12, 12→13 등 한 단계씩 지원 (단계 건너뛰기 금지)
#  - 지원 종료된 버전은 archive.debian.org 로 자동 전환
#  - snapper pre/post 스냅샷, 사전 점검, 로그, 롤백 안내
#
# 사용법
#   sudo ./debupgrade.sh --list                    # 버전 목록과 저장소 위치
#   sudo ./debupgrade.sh --check                   # 점검만 (변경 없음)
#   sudo ./debupgrade.sh                           # 현재 → 다음 버전
#   sudo ./debupgrade.sh --from 9 --to 10          # 명시 (from 은 현재 버전과 일치해야 함)
#   sudo ./debupgrade.sh --to trixie --yes         # 코드네임도 가능
#   sudo ./debupgrade.sh --noninteractive          # 설정파일 충돌 시 기존 파일 유지

set -Eeuo pipefail

LOG=/var/log/debupgrade.log
BACKUP_DIR=/var/backups/debupgrade-$(date +%Y%m%d-%H%M%S)
SNAPPER_CONFIG=root
MIN_FREE_MB=6000

MIRROR=https://deb.debian.org/debian
ARCHIVE=https://archive.debian.org/debian
SEC_MIRROR=https://deb.debian.org/debian-security
SEC_ARCHIVE=https://archive.debian.org/debian-security

FROM_ARG=""
TO_ARG=""
LIST_ONLY=0
CHECK_ONLY=0
ASSUME_YES=0
NONINTERACTIVE=0
PRE_NUM=""
APT_BASE=()

# 코드네임 ↔ 메이저 버전 (기본값. curl 로 조회한 최신 정보로 덮어씀)
declare -A VER=( [stretch]=9 [buster]=10 [bullseye]=11 [bookworm]=12 [trixie]=13 [forky]=14 )
declare -A NAME=()

# ---------- 유틸 ----------
c_red=$'\e[31m'; c_grn=$'\e[32m'; c_ylw=$'\e[33m'; c_cyn=$'\e[36m'; c_off=$'\e[0m'
info() { echo "${c_grn}[정보]${c_off} $*"; }
warn() { echo "${c_ylw}[경고]${c_off} $*"; }
die()  { echo "${c_red}[오류]${c_off} $*" >&2; exit 1; }

confirm() {
  [[ $ASSUME_YES -eq 1 ]] && return 0
  local ans
  read -r -p "$1 [y/N] " ans
  [[ $ans =~ ^[Yy]$ ]]
}

print_rollback() {
  cat <<EOF
  1) 스냅샷으로 롤백 (필요하면 복구 환경/라이브 USB에서):
       sudo snapper -c $SNAPPER_CONFIG rollback $PRE_NUM
       sudo reboot
  2) /boot, EFI 파티션은 스냅샷에 포함되지 않으므로 부팅 문제 시:
       sudo update-grub && sudo grub-install
  3) apt 설정 백업: $BACKUP_DIR/apt
EOF
}

on_error() {
  echo
  warn "$1번째 줄에서 실패했습니다. 로그: $LOG"
  if [[ -n $PRE_NUM ]]; then
    warn "업그레이드 전 스냅샷 #${PRE_NUM} 이 있습니다."
    print_rollback
  fi
}
trap 'on_error $LINENO' ERR

# ---------- curl 헬퍼 ----------
http_get()   { curl -fsSL --retry 2 --connect-timeout 5 --max-time 20 "$1"; }
url_exists() { curl -fsI --retry 1 --connect-timeout 5 --max-time 15 -o /dev/null "$1"; }

# Release 파일의 필드 값 (예: release_field stable Codename)
release_field() {
  http_get "$MIRROR/dists/$1/Release" 2>/dev/null \
    | awk -v k="$2" -F': ' '$1==k && !s {print $2; s=1}'
}

# 코드네임이 현재 어디에 있는지: mirror | archive | none
suite_location() {
  if url_exists "$MIRROR/dists/$1/Release";  then echo mirror;  return; fi
  if url_exists "$ARCHIVE/dists/$1/Release"; then echo archive; return; fi
  echo none
}

# curl 로 최신 stable/oldstable/oldoldstable 정보를 받아 표를 갱신
refresh_table() {
  local s c v
  for s in oldoldstable oldstable stable; do
    c=$(release_field "$s" Codename || true)
    v=$(release_field "$s" Version  || true)
    if [[ -n $c && -n ${v%%.*} ]]; then VER[$c]=${v%%.*}; fi
  done
  local k
  for k in "${!VER[@]}"; do NAME[${VER[$k]}]=$k; done
}

# "12", "12.5", "bookworm" → 코드네임
resolve_suite() {
  local a=${1,,} m
  if [[ $a =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    m=${a%%.*}
    [[ -n ${NAME[$m]:-} ]] || { echo "알 수 없는 버전: $1" >&2; return 1; }
    echo "${NAME[$m]}"
  elif [[ -n ${VER[$a]:-} ]]; then
    echo "$a"
  else
    echo "알 수 없는 버전/코드네임: $1" >&2; return 1
  fi
}

# 보안 저장소 suite 이름: 11(bullseye) 부터 'X-security', 그 이전은 'X/updates'
sec_suite() {
  if (( ${VER[$1]} >= 11 )); then echo "$1-security"; else echo "$1/updates"; fi
}

label() { echo "Debian ${VER[$1]} ($1)"; }

# ---------- 인자 ----------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --list) LIST_ONLY=1 ;;
    --check) CHECK_ONLY=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --noninteractive) NONINTERACTIVE=1 ;;
    --from) FROM_ARG="${2:-}"; shift ;;
    --to)   TO_ARG="${2:-}";   shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) die "알 수 없는 옵션: $1" ;;
  esac
  shift
done

command -v curl >/dev/null || die "curl 이 필요합니다: apt-get install curl"
[[ $EUID -eq 0 ]] || die "root 권한이 필요합니다 (sudo 사용)."

exec 9>/var/lock/debupgrade.lock
flock -n 9 || die "이미 debupgrade가 실행 중입니다."

mkdir -p "$(dirname "$LOG")"
exec > >(tee -a "$LOG") 2>&1
echo "===== debupgrade 시작: $(date) ====="

# ---------- 1. 버전 정보 (curl) ----------
info "데비안 미러에서 버전 정보 조회 중..."
refresh_table

if [[ $LIST_ONLY -eq 1 ]]; then
  printf '%-8s %-10s %s\n' 버전 코드네임 저장소
  for v in $(printf '%s\n' "${!NAME[@]}" | sort -n); do
    printf '%-8s %-10s %s\n' "$v" "${NAME[$v]}" "$(suite_location "${NAME[$v]}")"
  done
  exit 0
fi

. /etc/os-release
[[ ${ID:-} == debian ]] || die "데비안이 아닙니다 (ID=${ID:-?})."

CUR=${VERSION_CODENAME:-}
# 옛 버전(stretch 등)은 VERSION_CODENAME 이 없을 수 있음
[[ -n $CUR ]] || CUR=$(sed -n 's/^VERSION=.*(\(.*\)).*/\1/p' /etc/os-release | head -1)
[[ -n $CUR ]] || CUR=${NAME[${VERSION_ID%%.*}]:-}
[[ -n $CUR && -n ${VER[$CUR]:-} ]] || die "현재 버전을 판별할 수 없습니다 (codename='${CUR:-?}')."
FROM=$CUR

if [[ -n $FROM_ARG ]]; then
  want=$(resolve_suite "$FROM_ARG")
  [[ $want == "$FROM" ]] || die "--from $FROM_ARG ($(label "$want")) 이지만 실행 중인 시스템은 $(label "$FROM") 입니다."
fi

if [[ -n $TO_ARG ]]; then
  TARGET=$(resolve_suite "$TO_ARG")
else
  TARGET=${NAME[$(( VER[$FROM] + 1 ))]:-}
  [[ -n $TARGET ]] || die "$(label "$FROM") 다음 버전을 찾을 수 없습니다. --to 로 지정하세요."
fi

FROM_VER=${VER[$FROM]}
TO_VER=${VER[$TARGET]}
(( TO_VER > FROM_VER ))      || die "다운그레이드/동일 버전은 지원하지 않습니다 ($FROM_VER → $TO_VER)."
(( TO_VER == FROM_VER + 1 )) || die "한 번에 한 단계만 올릴 수 있습니다. $FROM_VER → $((FROM_VER+1)) 부터 순서대로 진행하세요."

FROM_LOC=$(suite_location "$FROM")
TO_LOC=$(suite_location "$TARGET")
[[ $TO_LOC != none ]] || die "$(label "$TARGET") 저장소를 미러/아카이브에서 찾을 수 없습니다."

if [[ $TO_LOC == archive ]]; then
  BASE=$ARCHIVE; SEC_BASE=$SEC_ARCHIVE
else
  BASE=$MIRROR;  SEC_BASE=$SEC_MIRROR
fi
if [[ $FROM_LOC == archive || $TO_LOC == archive ]]; then
  APT_BASE=(-o Acquire::Check-Valid-Until=false)
fi

# 테스트 버전 경고
testing_code=$(release_field testing Codename || true)
if [[ -n $testing_code && $TARGET == "$testing_code" ]]; then
  warn "$(label "$TARGET") 은(는) 아직 stable 이 아닌 testing 입니다."
  confirm "testing 으로 올리는 것이 맞습니까?" || exit 1
fi

echo
echo "${c_cyn}┌──────────────────────────────────────────────┐${c_off}"
printf  "${c_cyn}│${c_off}  업그레이드: %-32s${c_cyn}│${c_off}\n" "$(label "$FROM")"
printf  "${c_cyn}│${c_off}          →  %-32s${c_cyn}│${c_off}\n" "$(label "$TARGET")"
echo "${c_cyn}└──────────────────────────────────────────────┘${c_off}"
info "저장소 위치: $FROM=$FROM_LOC, $TARGET=$TO_LOC  (기준 URL: $BASE)"
info "릴리스 노트: https://www.debian.org/releases/$TARGET/releasenotes"
echo

# ---------- 2. 사전 점검 ----------
info "사전 점검 중..."

if [[ -n ${SSH_CONNECTION:-} && -z ${TMUX:-} && -z ${STY:-} ]]; then
  warn "SSH 접속 중인데 tmux/screen 안이 아닙니다. 연결이 끊기면 업그레이드가 깨질 수 있습니다."
  confirm "그래도 계속할까요?" || exit 1
fi

for ps in /sys/class/power_supply/AC* /sys/class/power_supply/ADP*; do
  if [[ -r $ps/online && $(cat "$ps/online") == 0 ]]; then
    warn "배터리로 구동 중입니다. 전원 어댑터를 연결하세요."
    confirm "계속할까요?" || exit 1
  fi
done

free_mb=$(df --output=avail -BM / | tail -1 | tr -dc '0-9')
(( free_mb >= MIN_FREE_MB )) || die "/ 여유 공간 부족: ${free_mb}MB (최소 ${MIN_FREE_MB}MB 필요)"
info "/ 여유 공간: ${free_mb}MB OK"

if dpkg --audit | grep -q .; then
  die "dpkg 상태에 문제가 있습니다: 'dpkg --configure -a' 실행 후 다시 시도하세요."
fi
holds=$(apt-mark showhold || true)
if [[ -n $holds ]]; then
  warn "hold 된 패키지가 있습니다:"; echo "$holds"
  confirm "계속할까요?" || exit 1
fi

command -v snapper >/dev/null || die "snapper 가 설치되어 있지 않습니다."
snapper -c "$SNAPPER_CONFIG" get-config >/dev/null 2>&1 || die "snapper 설정 '$SNAPPER_CONFIG' 이 없습니다."
info "/ 파일시스템: $(findmnt -no FSTYPE /), snapper 설정: $SNAPPER_CONFIG"
if [[ $(findmnt -no TARGET /boot 2>/dev/null || true) == /boot || -d /boot/efi && $(findmnt -no TARGET /boot/efi 2>/dev/null || true) == /boot/efi ]]; then
  warn "/boot 또는 /boot/efi 가 별도 파티션이면 스냅샷에 포함되지 않습니다 (/boot 는 tar 로 백업)."
fi

# 서드파티 저장소 탐지
mapfile -t THIRD < <(
  for f in /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; do
    [[ -e $f ]] || continue
    grep -qiE 'debian\.org|/debian' "$f" && continue
    echo "$f"
  done
)
if (( ${#THIRD[@]} )); then
  warn "서드파티 저장소 파일 (업그레이드 중 비활성화됨):"
  printf '   %s\n' "${THIRD[@]}"
fi

# 현재 버전 최신화 여부
if ! apt-get "${APT_BASE[@]}" update -qq; then
  die "현재($FROM) 저장소 갱신 실패. $FROM 이 archive 로 이동했다면 /etc/apt 소스를 archive.debian.org 로 바꿔야 합니다."
fi
pending=$(apt-get "${APT_BASE[@]}" -s upgrade | grep -c '^Inst' || true)
if (( pending > 0 )); then
  warn "현재 버전($FROM)에 미설치 업데이트 ${pending}개가 있습니다. 먼저 업데이트합니다."
  if [[ $CHECK_ONLY -eq 0 ]]; then
    apt-get "${APT_BASE[@]}" -y full-upgrade
  fi
fi

if [[ $CHECK_ONLY -eq 1 ]]; then
  info "점검 완료 (--check: 변경 없음)"
  exit 0
fi

echo
confirm "$(label "$FROM")  →  $(label "$TARGET") 업그레이드를 시작할까요?" || exit 1

# ---------- 3. 백업 ----------
info "설정 백업: $BACKUP_DIR"
mkdir -p "$BACKUP_DIR"
cp -a /etc/apt "$BACKUP_DIR/apt"
dpkg --get-selections > "$BACKUP_DIR/dpkg-selections.txt"
apt-mark showmanual   > "$BACKUP_DIR/apt-manual.txt"
dpkg -l               > "$BACKUP_DIR/dpkg-list.txt"
if [[ $(findmnt -no TARGET /boot 2>/dev/null || true) == /boot ]]; then
  tar -C / -czf "$BACKUP_DIR/boot.tar.gz" boot
fi

info "snapper pre 스냅샷 생성..."
PRE_NUM=$(snapper -c "$SNAPPER_CONFIG" create --type pre --print-number \
  --cleanup-algorithm number --description "debupgrade: $FROM($FROM_VER) -> $TARGET($TO_VER) (전)")
info "스냅샷 #$PRE_NUM 생성됨"

# ---------- 4. 저장소 교체 ----------
if (( ${#THIRD[@]} )); then
  for f in "${THIRD[@]}"; do mv -v "$f" "$f.debupgrade-disabled"; done
  printf '%s\n' "${THIRD[@]}" > "$BACKUP_DIR/disabled-sources.txt"
fi

info "apt 소스 교체: $FROM → $TARGET"
files=()
[[ -f /etc/apt/sources.list ]] && files+=(/etc/apt/sources.list)
for f in /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; do
  [[ -e $f ]] && files+=("$f")
done

SEC_T=$(sec_suite "$TARGET")

for f in "${files[@]}"; do
  # (a) 코드네임 교체 (보안 저장소 이름 규칙 변경 포함)
  sed -i -E \
    -e "s#${FROM}(/updates|-security)#${SEC_T}#g" \
    -e "s#\b${FROM}\b#${TARGET}#g" "$f"

  # (b) bookworm(12) 부터 펌웨어가 non-free-firmware 로 분리됨
  if [[ $TARGET == bookworm ]]; then
    sed -i -E 's#\bnon-free( |$)#non-free non-free-firmware\1#' "$f"
  fi

  # (c) 호스트 전환: 지원 종료 버전은 archive, 아니면 일반 미러
  if [[ $TO_LOC == archive ]]; then
    sed -i -E \
      -e 's#//(deb|security)\.debian\.org/debian-security#//archive.debian.org/debian-security#g' \
      -e 's#//security\.debian\.org/? #//archive.debian.org/debian-security #g' \
      -e 's#//(deb\.debian\.org|httpredir\.debian\.org|ftp\.[a-z0-9.]+\.debian\.org)/debian([/ ]|$)#//archive.debian.org/debian\2#g' "$f"
  else
    sed -i -E \
      -e 's#//archive\.debian\.org/debian-security#//deb.debian.org/debian-security#g' \
      -e 's#//archive\.debian\.org/debian([/ ]|$)#//deb.debian.org/debian\1#g' "$f"
  fi
done

# (d) 대상 버전에 실제로 없는 suite 는 제거 (예: archive 에 없는 -updates)
prune_suite() {
  local s=$1 f
  for f in "${files[@]}"; do
    case $f in
      *.list|*/sources.list)
        sed -i -E "\\#^[[:space:]]*deb(-src)?[[:space:]].*[[:space:]]${s}([[:space:]]|\$)#d" "$f" ;;
      *.sources)
        sed -i -E "/^Suites:/ s# ${s}( |\$)#\1#g" "$f" ;;
    esac
  done
}
for s in "${TARGET}-updates" "${TARGET}-backports" "${TARGET}-proposed-updates"; do
  if ! url_exists "$BASE/dists/$s/Release"; then
    warn "저장소에 없는 suite 제거: $s"; prune_suite "$s"
  fi
done
if ! url_exists "$SEC_BASE/dists/$SEC_T/Release"; then
  warn "저장소에 없는 보안 suite 제거: $SEC_T"; prune_suite "$SEC_T"
fi

# ---------- 5. 업그레이드 ----------
export DEBIAN_FRONTEND=noninteractive
APT_OPTS=(-y)
if (( NONINTERACTIVE )); then
  APT_OPTS+=(-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
else
  export DEBIAN_FRONTEND=dialog    # 설정파일 충돌 시 직접 선택
fi

info "패키지 목록 갱신"
apt-get "${APT_BASE[@]}" update

info "1단계: 최소 업그레이드 (신규 설치/삭제 없음)"
apt-get "${APT_BASE[@]}" "${APT_OPTS[@]}" upgrade --without-new-pkgs

info "2단계: 전체 업그레이드 (full-upgrade)"
apt-get "${APT_BASE[@]}" "${APT_OPTS[@]}" full-upgrade

# ---------- 6. 정리 ----------
info "불필요한 패키지 정리"
apt-get -y autoremove --purge || true
apt-get -y clean

info "snapper post 스냅샷 생성..."
snapper -c "$SNAPPER_CONFIG" create --type post --pre-number "$PRE_NUM" \
  --cleanup-algorithm number --description "debupgrade: $FROM($FROM_VER) -> $TARGET($TO_VER) (후)" >/dev/null

# ---------- 7. 마무리 ----------
. /etc/os-release
cat <<EOF

${c_grn}===== 업그레이드 완료 =====${c_off}
이전: $(label "$FROM")
목표: $(label "$TARGET")
현재: ${PRETTY_NAME}  (재부팅 후 커널/버전 반영)
백업 폴더: $BACKUP_DIR
로그:      $LOG

[할 일]
 - 비활성화한 서드파티 저장소는 '*.debupgrade-disabled' 로 남아 있습니다.
   $TARGET 를 지원하는지 확인 후 이름을 되돌리세요.
 - 다음 단계로 올리려면 재부팅 후 다시 실행하세요 (예: $TO_VER → $((TO_VER+1))).
 - 문제가 생기면 스냅샷 #$PRE_NUM 로 롤백:
EOF
print_rollback

if confirm $'\n지금 재부팅할까요?'; then
  systemctl reboot
fi
