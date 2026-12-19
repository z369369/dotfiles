#!/usr/bin/env bash
# debupgrade - Automatic upgrade to the next Debian release (mintupgrade style)
#
# Features
#  - Queries version/codename info from the Debian mirror (Release files) via curl
#  - Always shows and confirms FROM -> TO
#  - Supports one step at a time: 9->10, 10->11, 11->12, 12->13, ... (no skipping)
#  - Automatically switches to archive.debian.org for end-of-life releases
#  - snapper pre/post snapshots (optional), pre-flight checks, logging, rollback instructions
#
# Usage
#   sudo ./debupgrade.sh --list                    # list versions and repo locations
#   sudo ./debupgrade.sh --check                   # checks only (no changes)
#   sudo ./debupgrade.sh                           # current -> next version
#   sudo ./debupgrade.sh --from 9 --to 10          # explicit (--from must match the running version)
#   sudo ./debupgrade.sh --to trixie --yes         # codenames also work
#   sudo ./debupgrade.sh --noninteractive          # keep existing files on config conflicts
#   sudo ./debupgrade.sh --no-snapshot             # skip snapper (no snapshot, no rollback)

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
USE_SNAPPER=1
PRE_NUM=""
APT_BASE=()

# Codename <-> major version (defaults; overwritten with the latest info fetched via curl)
declare -A VER=( [stretch]=9 [buster]=10 [bullseye]=11 [bookworm]=12 [trixie]=13 [forky]=14 )
declare -A NAME=()

# ---------- utilities ----------
c_red=$'\e[31m'; c_grn=$'\e[32m'; c_ylw=$'\e[33m'; c_cyn=$'\e[36m'; c_off=$'\e[0m'
info() { echo "${c_grn}[INFO]${c_off} $*"; }
warn() { echo "${c_ylw}[WARN]${c_off} $*"; }
die()  { echo "${c_red}[ERROR]${c_off} $*" >&2; exit 1; }

confirm() {
  [[ $ASSUME_YES -eq 1 ]] && return 0
  local ans
  read -r -p "$1 [y/N] " ans
  [[ $ans =~ ^[Yy]$ ]]
}

print_rollback() {
  if [[ -z $PRE_NUM ]]; then
    cat <<EOF
  No snapshot was taken, so there is no automatic rollback.
  1) apt configuration backup: $BACKUP_DIR/apt
  2) Package lists: $BACKUP_DIR/dpkg-selections.txt, $BACKUP_DIR/apt-manual.txt
  3) If boot fails: sudo update-grub && sudo grub-install
EOF
    return 0
  fi
  cat <<EOF
  1) Roll back to the snapshot (from a recovery environment / live USB if needed):
       sudo snapper -c $SNAPPER_CONFIG rollback $PRE_NUM
       sudo reboot
  2) /boot and the EFI partition are not included in snapshots, so if boot fails:
       sudo update-grub && sudo grub-install
  3) apt configuration backup: $BACKUP_DIR/apt
EOF
}

on_error() {
  echo
  warn "Failed at line $1. Log: $LOG"
  if [[ -n $PRE_NUM ]]; then
    warn "A pre-upgrade snapshot #${PRE_NUM} exists."
    print_rollback
  fi
}
trap 'on_error $LINENO' ERR

# ---------- curl helpers ----------
http_get()   { curl -fsSL --retry 2 --connect-timeout 5 --max-time 20 "$1"; }
url_exists() { curl -fsI --retry 1 --connect-timeout 5 --max-time 15 -o /dev/null "$1"; }

# Field value from a Release file (e.g. release_field stable Codename)
release_field() {
  http_get "$MIRROR/dists/$1/Release" 2>/dev/null \
    | awk -v k="$2" -F': ' '$1==k && !s {print $2; s=1}'
}

# Where a codename currently lives: mirror | archive | none
suite_location() {
  if url_exists "$MIRROR/dists/$1/Release";  then echo mirror;  return; fi
  if url_exists "$ARCHIVE/dists/$1/Release"; then echo archive; return; fi
  echo none
}

# Fetch latest stable/oldstable/oldoldstable info via curl and refresh the table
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

# "12", "12.5", "bookworm" -> codename
resolve_suite() {
  local a=${1,,} m
  if [[ $a =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    m=${a%%.*}
    [[ -n ${NAME[$m]:-} ]] || { echo "Unknown version: $1" >&2; return 1; }
    echo "${NAME[$m]}"
  elif [[ -n ${VER[$a]:-} ]]; then
    echo "$a"
  else
    echo "Unknown version/codename: $1" >&2; return 1
  fi
}

# Security repo suite name: 'X-security' from 11 (bullseye) on, 'X/updates' before that
sec_suite() {
  if (( ${VER[$1]} >= 11 )); then echo "$1-security"; else echo "$1/updates"; fi
}

label() { echo "Debian ${VER[$1]} ($1)"; }

# ---------- arguments ----------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --list) LIST_ONLY=1 ;;
    --check) CHECK_ONLY=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --noninteractive) NONINTERACTIVE=1 ;;
    --no-snapshot|--no-snapper) USE_SNAPPER=0 ;;
    --from) FROM_ARG="${2:-}"; shift ;;
    --to)   TO_ARG="${2:-}";   shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
  shift
done

command -v curl >/dev/null || die "curl is required: apt-get install curl"
[[ $EUID -eq 0 ]] || die "Root privileges required (use sudo)."

exec 9>/var/lock/debupgrade.lock
flock -n 9 || die "debupgrade is already running."

mkdir -p "$(dirname "$LOG")"
exec > >(tee -a "$LOG") 2>&1
echo "===== debupgrade started: $(date) ====="

# ---------- 1. Version info (curl) ----------
info "Fetching version info from the Debian mirror..."
refresh_table

if [[ $LIST_ONLY -eq 1 ]]; then
  printf '%-8s %-10s %s\n' VERSION CODENAME REPOSITORY
  for v in $(printf '%s\n' "${!NAME[@]}" | sort -n); do
    printf '%-8s %-10s %s\n' "$v" "${NAME[$v]}" "$(suite_location "${NAME[$v]}")"
  done
  exit 0
fi

. /etc/os-release
[[ ${ID:-} == debian ]] || die "This is not Debian (ID=${ID:-?})."

CUR=${VERSION_CODENAME:-}
# Old releases (e.g. stretch) may not have VERSION_CODENAME
[[ -n $CUR ]] || CUR=$(sed -n 's/^VERSION=.*(\(.*\)).*/\1/p' /etc/os-release | head -1)
[[ -n $CUR ]] || CUR=${NAME[${VERSION_ID%%.*}]:-}
[[ -n $CUR && -n ${VER[$CUR]:-} ]] || die "Cannot determine the current version (codename='${CUR:-?}')."
FROM=$CUR

if [[ -n $FROM_ARG ]]; then
  want=$(resolve_suite "$FROM_ARG")
  [[ $want == "$FROM" ]] || die "--from $FROM_ARG ($(label "$want")) was given, but the running system is $(label "$FROM")."
fi

if [[ -n $TO_ARG ]]; then
  TARGET=$(resolve_suite "$TO_ARG")
else
  TARGET=${NAME[$(( VER[$FROM] + 1 ))]:-}
  [[ -n $TARGET ]] || die "Cannot find a release after $(label "$FROM"). Specify one with --to."
fi

FROM_VER=${VER[$FROM]}
TO_VER=${VER[$TARGET]}
(( TO_VER > FROM_VER ))      || die "Downgrade/same-version is not supported ($FROM_VER -> $TO_VER)."
(( TO_VER == FROM_VER + 1 )) || die "Only one step at a time is allowed. Start with $FROM_VER -> $((FROM_VER+1)) and proceed in order."

FROM_LOC=$(suite_location "$FROM")
TO_LOC=$(suite_location "$TARGET")
[[ $TO_LOC != none ]] || die "Cannot find a repository for $(label "$TARGET") on the mirror or archive."

if [[ $TO_LOC == archive ]]; then
  BASE=$ARCHIVE; SEC_BASE=$SEC_ARCHIVE
else
  BASE=$MIRROR;  SEC_BASE=$SEC_MIRROR
fi
if [[ $FROM_LOC == archive || $TO_LOC == archive ]]; then
  APT_BASE=(-o Acquire::Check-Valid-Until=false)
fi

# Testing release warning
testing_code=$(release_field testing Codename || true)
if [[ -n $testing_code && $TARGET == "$testing_code" ]]; then
  warn "$(label "$TARGET") is testing, not stable yet."
  confirm "Are you sure you want to upgrade to testing?" || exit 1
fi

echo
echo "${c_cyn}┌──────────────────────────────────────────────┐${c_off}"
printf  "${c_cyn}│${c_off}  Upgrade:    %-32s${c_cyn}│${c_off}\n" "$(label "$FROM")"
printf  "${c_cyn}│${c_off}          ->  %-32s${c_cyn}│${c_off}\n" "$(label "$TARGET")"
echo "${c_cyn}└──────────────────────────────────────────────┘${c_off}"
info "Repository locations: $FROM=$FROM_LOC, $TARGET=$TO_LOC  (base URL: $BASE)"
info "Release notes: https://www.debian.org/releases/$TARGET/releasenotes"
echo

# ---------- 2. Pre-flight checks ----------
info "Running pre-flight checks..."

if [[ -n ${SSH_CONNECTION:-} && -z ${TMUX:-} && -z ${STY:-} ]]; then
  warn "You are connected via SSH but not inside tmux/screen. The upgrade may break if the connection drops."
  confirm "Continue anyway?" || exit 1
fi

for ps in /sys/class/power_supply/AC* /sys/class/power_supply/ADP*; do
  if [[ -r $ps/online && $(cat "$ps/online") == 0 ]]; then
    warn "Running on battery. Please connect the power adapter."
    confirm "Continue?" || exit 1
  fi
done

free_mb=$(df --output=avail -BM / | tail -1 | tr -dc '0-9')
(( free_mb >= MIN_FREE_MB )) || die "Not enough free space on /: ${free_mb}MB (at least ${MIN_FREE_MB}MB required)"
info "Free space on /: ${free_mb}MB OK"

if dpkg --audit | grep -q .; then
  die "There is a problem with the dpkg state: run 'dpkg --configure -a' and try again."
fi
holds=$(apt-mark showhold || true)
if [[ -n $holds ]]; then
  warn "There are packages on hold:"; echo "$holds"
  confirm "Continue?" || exit 1
fi

if (( USE_SNAPPER )); then
  if ! command -v snapper >/dev/null; then
    warn "snapper is not installed."
    USE_SNAPPER=0
  elif ! snapper -c "$SNAPPER_CONFIG" get-config >/dev/null 2>&1; then
    warn "snapper config '$SNAPPER_CONFIG' does not exist."
    USE_SNAPPER=0
  fi
  if (( ! USE_SNAPPER )); then
    warn "Continuing without a snapshot means there is NO easy rollback."
    confirm "Continue without a snapshot?" || exit 1
  fi
fi
if (( USE_SNAPPER )); then
  info "/ filesystem: $(findmnt -no FSTYPE /), snapper config: $SNAPPER_CONFIG"
else
  info "Snapshots disabled (no snapper). Only an apt/package-list backup will be made."
fi
if (( USE_SNAPPER )) && [[ $(findmnt -no TARGET /boot 2>/dev/null || true) == /boot || -d /boot/efi && $(findmnt -no TARGET /boot/efi 2>/dev/null || true) == /boot/efi ]]; then
  warn "If /boot or /boot/efi is a separate partition, it is not included in snapshots (/boot is backed up with tar)."
fi

# Detect third-party repositories
mapfile -t THIRD < <(
  for f in /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; do
    [[ -e $f ]] || continue
    grep -qiE 'debian\.org|/debian' "$f" && continue
    echo "$f"
  done
)
if (( ${#THIRD[@]} )); then
  warn "Third-party repository files (will be disabled during the upgrade):"
  printf '   %s\n' "${THIRD[@]}"
fi

# Is the current release fully up to date?
if ! apt-get "${APT_BASE[@]}" update -qq; then
  die "Failed to refresh the current ($FROM) repositories. If $FROM was moved to the archive, change the /etc/apt sources to archive.debian.org."
fi
pending=$(apt-get "${APT_BASE[@]}" -s upgrade | grep -c '^Inst' || true)
if (( pending > 0 )); then
  warn "The current release ($FROM) has ${pending} pending updates. Installing them first."
  if [[ $CHECK_ONLY -eq 0 ]]; then
    apt-get "${APT_BASE[@]}" -y full-upgrade
  fi
fi

if [[ $CHECK_ONLY -eq 1 ]]; then
  info "Checks complete (--check: no changes made)"
  exit 0
fi

echo
confirm "$(label "$FROM")  ->  $(label "$TARGET"): start the upgrade?" || exit 1

# ---------- 3. Backup ----------
info "Backing up configuration: $BACKUP_DIR"
mkdir -p "$BACKUP_DIR"
cp -a /etc/apt "$BACKUP_DIR/apt"
dpkg --get-selections > "$BACKUP_DIR/dpkg-selections.txt"
apt-mark showmanual   > "$BACKUP_DIR/apt-manual.txt"
dpkg -l               > "$BACKUP_DIR/dpkg-list.txt"
if [[ $(findmnt -no TARGET /boot 2>/dev/null || true) == /boot ]]; then
  tar -C / -czf "$BACKUP_DIR/boot.tar.gz" boot
fi

if (( USE_SNAPPER )); then
  info "Creating snapper pre snapshot..."
  PRE_NUM=$(snapper -c "$SNAPPER_CONFIG" create --type pre --print-number \
    --cleanup-algorithm number --description "debupgrade: $FROM($FROM_VER) -> $TARGET($TO_VER) (before)")
  info "Snapshot #$PRE_NUM created"
else
  warn "Skipping snapshot (snapper not used)."
fi

# ---------- 4. Switch repositories ----------
if (( ${#THIRD[@]} )); then
  for f in "${THIRD[@]}"; do mv -v "$f" "$f.debupgrade-disabled"; done
  printf '%s\n' "${THIRD[@]}" > "$BACKUP_DIR/disabled-sources.txt"
fi

info "Switching apt sources: $FROM -> $TARGET"
files=()
[[ -f /etc/apt/sources.list ]] && files+=(/etc/apt/sources.list)
for f in /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; do
  [[ -e $f ]] && files+=("$f")
done

SEC_T=$(sec_suite "$TARGET")

for f in "${files[@]}"; do
  # (a) Replace codename (including the security repo naming change)
  sed -i -E \
    -e "s#${FROM}(/updates|-security)#${SEC_T}#g" \
    -e "s#\b${FROM}\b#${TARGET}#g" "$f"

  # (b) From bookworm (12) on, firmware is split into non-free-firmware
  if [[ $TARGET == bookworm ]]; then
    sed -i -E 's#\bnon-free( |$)#non-free non-free-firmware\1#' "$f"
  fi

  # (c) Host switch: archive for end-of-life releases, regular mirror otherwise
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

# (d) Remove suites that do not actually exist for the target (e.g. -updates missing from the archive)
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
    warn "Removing suite that does not exist in the repository: $s"; prune_suite "$s"
  fi
done
if ! url_exists "$SEC_BASE/dists/$SEC_T/Release"; then
  warn "Removing security suite that does not exist in the repository: $SEC_T"; prune_suite "$SEC_T"
fi

# ---------- 5. Upgrade ----------
export DEBIAN_FRONTEND=noninteractive
APT_OPTS=(-y)
if (( NONINTERACTIVE )); then
  APT_OPTS+=(-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
else
  export DEBIAN_FRONTEND=dialog    # choose manually on config file conflicts
fi

info "Refreshing package lists"
apt-get "${APT_BASE[@]}" update

info "Step 1: minimal upgrade (no new installs/removals)"
apt-get "${APT_BASE[@]}" "${APT_OPTS[@]}" upgrade --without-new-pkgs

info "Step 2: full upgrade (full-upgrade)"
apt-get "${APT_BASE[@]}" "${APT_OPTS[@]}" full-upgrade

# ---------- 6. Cleanup ----------
info "Cleaning up unneeded packages"
apt-get -y autoremove --purge || true
apt-get -y clean

if [[ -n $PRE_NUM ]]; then
  info "Creating snapper post snapshot..."
  snapper -c "$SNAPPER_CONFIG" create --type post --pre-number "$PRE_NUM" \
    --cleanup-algorithm number --description "debupgrade: $FROM($FROM_VER) -> $TARGET($TO_VER) (after)" >/dev/null
fi

# ---------- 7. Wrap-up ----------
. /etc/os-release
cat <<EOF

${c_grn}===== Upgrade complete =====${c_off}
From:   $(label "$FROM")
Target: $(label "$TARGET")
Now:    ${PRETTY_NAME}  (kernel/version take effect after reboot)
Backup folder: $BACKUP_DIR
Log:           $LOG

[To do]
 - Disabled third-party repositories remain as '*.debupgrade-disabled'.
   Check whether they support $TARGET, then rename them back.
 - To go to the next release, reboot and run this again (e.g. $TO_VER -> $((TO_VER+1))).
 - If something goes wrong, see the rollback notes below:
EOF
print_rollback

if confirm $'\nReboot now?'; then
  systemctl reboot
fi
