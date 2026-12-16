#!/usr/bin/env bash
# @DESC: GIT repo에 백업
# @TAGS: GIT, xfce, etc, config backup
# @USAGE: gemini_backup.sh
set -e

SYSTEM_PATHS=(
    "/etc/apt"
    "/etc/bluetooth"
    "/etc/conky"
    "/etc/cups"
    "/etc/default/grub"
    "/etc/fstab"
    "/etc/grub.d"
    "/etc/lightdm"
    "/etc/pam.d"
    "/etc/ssh/sshd_config"
    "/etc/ufw"
    "/etc/network"
    "/etc/xdg"
)

BACKUP_DIR="/home/lwh/.dot"
echo "=========================================="
echo " 고도화된 시스템 구성 백업을 시작합니다."
echo "=========================================="

# 기본 디렉토리 생성
mkdir -p "$BACKUP_DIR"

# 1. APT 패키지 리스트 및 저장소 백업
echo "[1/7] APT 패키지 및 저장소(Sources/Keyrings) 백업 중..."
apt-mark showmanual > "$BACKUP_DIR/apt-packages.list"

# 2. Flatpak 애플리케이션 리스트 백업
if command -v flatpak &> /dev/null; then
    echo "[2/7] Flatpak 애플리케이션 리스트 백업 중..."
    flatpak list --app --columns=application > "$BACKUP_DIR/flatpak-packages.list"
fi

#echo "[6/6] config (~/.config) 정리 중..."
sudo rm -rf "$BACKUP_DIR/bash/.config/syncthing/index-v0.14.0.db"


echo "[7/7] 시스템 설정(/etc) 백업 중..."
for src in "${SYSTEM_PATHS[@]}"; do
    if [ ! -e "$src" ]; then
        echo "  - $src 없음, 건너뜁니다."
        continue
    fi

    # /etc/ssh -> $BACKUP_DIR/etc/ssh 처럼 원본 경로 구조를 유지
    dest="$BACKUP_DIR$src"

    echo "  - $src 백업 중..."
    if [ -d "$src" ]; then
        sudo mkdir -p "$dest"
        sudo rsync -a --delete "$src/" "$dest/"
    else
        sudo mkdir -p "$(dirname "$dest")"
        sudo cp -a "$src" "$dest"
    fi
done


# Git 관리를 위해 백업된 파일의 소유권을 현재 사용자로 변경
sudo chown -R "$(whoami):$(whoami)" "$BACKUP_DIR/etc"

echo ""

#dont delete under command 
cd ~/.dot

ts="$(date +%F-%H%M%S)"

stow -t "$HOME" --adopt bash
stow -t "$HOME/.config" --adopt config
#stow -t "$HOME/.local/bin" --adopt local_bin
#stow -t "$HOME/.local/share" --adopt local_share

git add .
git commit -m "backup-${ts}"
git push

echo "=========================================="
echo " 백업 Complete "
echo "=========================================="
