#!/bin/bash
# @DESC: download 폴더 정리, rsync로 백업디스크로 복사
# @TAGS: download, organizer, backup
# @USAGE: organize.sh


DEST=/media/lwh/lwh_backup

# Verify that the target disk is mounted (to prevent `--delete` from operating on the wrong location if it is unmounted).
mountpoint -q "$DEST" || { echo "백업 디스크가 마운트되지 않았습니다: $DEST" >&2; exit 1; }

cd ~

# -R(--relative): "./" Process in a single call while preserving the relative path.
# Since bash expands globs, non-existent entries are ignored as nullglobs.
shopt -s nullglob

SRC=(
  ./.bash*
  ./.conkyrc ./.config ./.key ./.mozilla ./.ssh ./.xfce4 ./.xprofile
  ./.fonts ./.icons ./.themes
  ./Desktop ./git ./phone
  ./Downloads/program*
)

#nice -n 10 ionice -c3 rsync -aRh --delete \
nice -n 10 ionice -c3 rsync -aRh --delete \
  --info=stats1,progress2 \
  --exclude='/.config/*/Cache/' \
  --exclude='/.config/*/Code Cache/' \
  --exclude='/.config/*/GPUCache/' \
  --exclude='node_modules/' \
  "${SRC[@]}" "$DEST/"

notify-send '파일 정리' '파일 정리가 완료되었습니다!'
