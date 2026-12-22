#!/bin/bash
# @DESC:  fix_bluetooth
# @TAGS:  
# @USAGE: fix_bluetooth.sh

#!/usr/bin/env bash
# btfix.sh - 블루투스 자동 점검/복구 (Debian 13)
# 사용법: ./btfix.sh [--check] [MAC]     (sudo 없이 일반 사용자로 실행)
set -u
export PATH="$PATH:/usr/sbin:/sbin"

CHECK=0
MAC="74:45:CE:6A:C3:FF"
for a in "$@"; do
  case "$a" in
    --check) CHECK=1 ;;
    ??:??:??:??:??:??) MAC="${a^^}" ;;
    *) echo "사용법: $0 [--check] [MAC]"; exit 2 ;;
  esac
done

ok()   { echo "[정상] $*"; }
warn() { echo "[문제] $*"; }
info() { echo "  -> $*"; }
die()  { warn "$*"; exit 1; }
# 점검 모드면 실행하지 않음
fix()  { if (( CHECK )); then info "(점검 모드) 건너뜀: $*"; return 1; fi; info "실행: $*"; "$@"; }
has()  { bluetoothctl info "$MAC" 2>/dev/null | grep -q "$1: yes"; }

(( EUID != 0 )) || die "sudo 없이 실행하세요. 필요할 때만 sudo를 요청합니다."
command -v bluetoothctl >/dev/null || die "bluez가 없습니다: sudo apt install bluez"

# 1. 서비스
if systemctl is-active --quiet bluetooth; then
  ok "bluetooth 서비스 실행 중"
else
  warn "bluetooth 서비스 중지됨"
  fix sudo systemctl enable --now bluetooth
fi

# 2. 차단(rfkill)
if command -v rfkill >/dev/null; then
  if rfkill list bluetooth | grep -q "Soft blocked: yes"; then
    warn "소프트 차단됨"; fix sudo "$(command -v rfkill)" unblock bluetooth
  fi
  rfkill list bluetooth | grep -q "Hard blocked: yes" && warn "하드웨어 차단됨: 스위치/BIOS 확인"
else
  info "rfkill 없음 (필요하면: sudo apt install rfkill)"
fi

# 3. 어댑터
if ! bluetoothctl show 2>/dev/null | grep -q "^Controller"; then
  warn "어댑터가 인식되지 않음"
  fix sudo modprobe -r btusb && fix sudo modprobe btusb
  fix sudo systemctl restart bluetooth
  sleep 3
  if ! bluetoothctl show 2>/dev/null | grep -q "^Controller"; then
    die "어댑터 없음. PC 전원을 완전히 껐다 켜고 'sudo dmesg | grep -i bluetooth' 확인"
  fi
fi
if ! bluetoothctl show | grep -q "Powered: yes"; then
  warn "어댑터 전원 꺼짐"; fix bluetoothctl power on; sleep 2
fi
bluetoothctl show | grep -q "Powered: yes" && ok "어댑터 켜짐"

# 4. 오디오 패키지
if command -v pactl >/dev/null; then
  if LANG=C pactl info 2>/dev/null | grep -q "PipeWire"; then
    PKG=libspa-0.2-bluetooth
  else
    PKG=pulseaudio-module-bluetooth
  fi
  if dpkg -s "$PKG" 2>/dev/null | grep -q "^Status: install ok installed"; then
    ok "$PKG 설치됨"
  else
    warn "$PKG 없음"
    fix sudo apt install -y "$PKG" && info "설치 후 로그아웃했다가 다시 로그인하세요"
  fi
fi

# 5. 기기 연결
if has Connected; then ok "$MAC 이미 연결됨"; exit 0; fi
warn "$MAC 연결 안 됨"
(( CHECK )) && exit 1

if has Paired; then
  info "연결 시도"
  bluetoothctl --timeout 15 connect "$MAC" >/dev/null 2>&1
  has Connected && { ok "연결 성공"; exit 0; }
fi

read -rp "기기를 페어링 모드로 만든 뒤 Enter (취소: Ctrl+C) "
LOG=$(mktemp)
trap 'kill "${SCAN:-}" 2>/dev/null; rm -f "$LOG"' EXIT
info "20초 검색 중"
bluetoothctl --timeout 20 scan on >"$LOG" 2>&1
grep -Eq "NEW.*Device $MAC|Device $MAC RSSI" "$LOG" ||
  die "기기가 검색되지 않음: 전원, 배터리, 페어링 모드, 다른 기기와의 연결을 확인하세요 (PC 설정은 변경하지 않았습니다)"
ok "기기 검색됨"

if has Paired; then
  read -rp "기존 페어링을 삭제하고 다시 등록할까요? [y/N] " ans
  [[ $ans == [yY] ]] || exit 1
  bluetoothctl remove "$MAC" >/dev/null
fi

bluetoothctl --timeout 45 scan on >/dev/null 2>&1 &
SCAN=$!
sleep 8
info "페어링"
bluetoothctl --agent NoInputNoOutput --timeout 20 pair "$MAC"
has Paired || die "페어링 실패: 위 메시지를 확인하세요"
bluetoothctl trust "$MAC" >/dev/null
info "연결"
bluetoothctl --timeout 15 connect "$MAC"
sleep 2
has Connected && { ok "연결 성공"; exit 0; }
die "연결 실패: journalctl -u bluetooth -n 30 결과를 확인하세요"