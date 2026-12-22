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

L 1000 1000 /home/lwh/.config/cubocore/activities ../../.dot/config/cubocore/activities
L 1000 1000 /home/lwh/.config/cubocore/coreapps.conf ../../.dot/config/cubocore/coreapps.conf
L 1000 1000 /home/lwh/.config/interpreter/SingletonLock lwh-main-15126
L 1000 1000 /home/lwh/.config/interpreter/SingletonSocket /tmp/scoped_dirVZbJbO/SingletonSocket
L 1000 1000 /home/lwh/.config/interpreter/SingletonCookie 187146986325376068
L 1000 1000 /home/lwh/.config/interpreter/codex-home/tmp/arg0/codex-arg0bXpxyR/apply_patch /opt/Interpreter/resources/interpreter-app-server
L 1000 1000 /home/lwh/.config/interpreter/codex-home/tmp/arg0/codex-arg0bXpxyR/applypatch /opt/Interpreter/resources/interpreter-app-server
L 1000 1000 /home/lwh/.config/interpreter/codex-home/tmp/arg0/codex-arg0bXpxyR/codex-linux-sandbox /opt/Interpreter/resources/interpreter-app-server
L 1000 1000 /home/lwh/.config/interpreter/codex-home/tmp/arg0/codex-arg0bXpxyR/codex-execve-wrapper /opt/Interpreter/resources/interpreter-app-server
L 1000 1000 /home/lwh/.config/interpreter/codex-home/tmp/arg0/codex-arg0Ep76Kw/apply_patch /opt/Interpreter/resources/interpreter-app-server
L 1000 1000 /home/lwh/.config/interpreter/codex-home/tmp/arg0/codex-arg0Ep76Kw/applypatch /opt/Interpreter/resources/interpreter-app-server
L 1000 1000 /home/lwh/.config/interpreter/codex-home/tmp/arg0/codex-arg0Ep76Kw/codex-linux-sandbox /opt/Interpreter/resources/interpreter-app-server
L 1000 1000 /home/lwh/.config/interpreter/codex-home/tmp/arg0/codex-arg0Ep76Kw/codex-execve-wrapper /opt/Interpreter/resources/interpreter-app-server
L 1000 1000 /home/lwh/.config/Interpreter/SingletonLock lwh-main-30698
L 1000 1000 /home/lwh/.config/Interpreter/SingletonSocket /tmp/scoped_dir5ai3b5/SingletonSocket
L 1000 1000 /home/lwh/.config/Interpreter/SingletonCookie 4652555536033366954
L 1000 1000 /home/lwh/.config/nvm/versions/node/v24.20.0/bin/corepack ../lib/node_modules/corepack/dist/corepack.js
L 1000 1000 /home/lwh/.config/nvm/versions/node/v24.20.0/bin/npx ../lib/node_modules/npm/bin/npx-cli.js
L 1000 1000 /home/lwh/.config/nvm/versions/node/v24.20.0/bin/npm ../lib/node_modules/npm/bin/npm-cli.js
L 1000 1000 /home/lwh/.config/mpv/mpv.conf ../../.dot/config/mpv/mpv.conf
L 1000 1000 /home/lwh/.config/.gsd-keyboard.settings-ported ../.dot/config/.gsd-keyboard.settings-ported
L 1000 1000 /home/lwh/.config/FreeCAD ../.dot/config/FreeCAD
L 1000 1000 /home/lwh/.config/GNOME-xdg-terminals.list ../.dot/config/GNOME-xdg-terminals.list
L 1000 1000 /home/lwh/.config/QtProject.conf ../.dot/config/QtProject.conf
L 1000 1000 /home/lwh/.config/ReText\ project ../.dot/config/ReText\ project
L 1000 1000 /home/lwh/.config/Recoll.org ../.dot/config/Recoll.org
L 1000 1000 /home/lwh/.config/Rygel ../.dot/config/Rygel
L 1000 1000 /home/lwh/.config/Thunar ../.dot/config/Thunar
L 1000 1000 /home/lwh/.config/auto-updates-policy ../.dot/config/auto-updates-policy
L 1000 1000 /home/lwh/.config/autostart ../.dot/config/autostart
L 1000 1000 /home/lwh/.config/bauh ../.dot/config/bauh
L 1000 1000 /home/lwh/.config/bleachbit ../.dot/config/bleachbit
L 1000 1000 /home/lwh/.config/calibre ../.dot/config/calibre
L 1000 1000 /home/lwh/.config/catfish ../.dot/config/catfish
L 1000 1000 /home/lwh/.config/connections.db ../.dot/config/connections.db
L 1000 1000 /home/lwh/.config/dconf ../.dot/config/dconf
L 1000 1000 /home/lwh/.config/devilspie2 ../.dot/config/devilspie2
L 1000 1000 /home/lwh/.config/dleyna-renderer-service.conf ../.dot/config/dleyna-renderer-service.conf
L 1000 1000 /home/lwh/.config/dnfdragora.yaml ../.dot/config/dnfdragora.yaml
L 1000 1000 /home/lwh/.config/enchant ../.dot/config/enchant
L 1000 1000 /home/lwh/.config/evolution ../.dot/config/evolution
L 1000 1000 /home/lwh/.config/eza ../.dot/config/eza
L 1000 1000 /home/lwh/.config/fcitx ../.dot/config/fcitx
L 1000 1000 /home/lwh/.config/fcitx5 ../.dot/config/fcitx5
L 1000 1000 /home/lwh/.config/fsearch ../.dot/config/fsearch
L 1000 1000 /home/lwh/.config/gnome-initial-setup-done ../.dot/config/gnome-initial-setup-done
L 1000 1000 /home/lwh/.config/gsconnect ../.dot/config/gsconnect
L 1000 1000 /home/lwh/.config/gthumb ../.dot/config/gthumb
L 1000 1000 /home/lwh/.config/gtk-2.0 ../.dot/config/gtk-2.0
L 1000 1000 /home/lwh/.config/gtk-3.0 ../.dot/config/gtk-3.0
L 1000 1000 /home/lwh/.config/gtk-4.0 ../.dot/config/gtk-4.0
L 1000 1000 /home/lwh/.config/keepassxc ../.dot/config/keepassxc
L 1000 1000 /home/lwh/.config/kritadisplayrc ../.dot/config/kritadisplayrc
L 1000 1000 /home/lwh/.config/kritarc ../.dot/config/kritarc
L 1000 1000 /home/lwh/.config/libreoffice ../.dot/config/libreoffice
L 1000 1000 /home/lwh/.config/mimeapps.list ../.dot/config/mimeapps.list
L 1000 1000 /home/lwh/.config/monitors.xml ../.dot/config/monitors.xml
L 1000 1000 /home/lwh/.config/mov-cli ../.dot/config/mov-cli
L 1000 1000 /home/lwh/.config/nautilus ../.dot/config/nautilus
L 1000 1000 /home/lwh/.config/nemo ../.dot/config/nemo
L 1000 1000 /home/lwh/.config/neofetch ../.dot/config/neofetch
L 1000 1000 /home/lwh/.config/net.golbin.hop ../.dot/config/net.golbin.hop
L 1000 1000 /home/lwh/.config/org.keshavnrj.ubuntu ../.dot/config/org.keshavnrj.ubuntu
L 1000 1000 /home/lwh/.config/org.kiwitalk.kiwitalk ../.dot/config/org.kiwitalk.kiwitalk
L 1000 1000 /home/lwh/.config/pamac ../.dot/config/pamac
L 1000 1000 /home/lwh/.config/pavucontrol.ini ../.dot/config/pavucontrol.ini
L 1000 1000 /home/lwh/.config/pdfcraft ../.dot/config/pdfcraft
L 1000 1000 /home/lwh/.config/photocraft ../.dot/config/photocraft
L 1000 1000 /home/lwh/.config/plank ../.dot/config/plank
L 1000 1000 /home/lwh/.config/procps ../.dot/config/procps
L 1000 1000 /home/lwh/.config/psd ../.dot/config/psd
L 1000 1000 /home/lwh/.config/pulse ../.dot/config/pulse
L 1000 1000 /home/lwh/.config/quodlibet ../.dot/config/quodlibet
L 1000 1000 /home/lwh/.config/remmina ../.dot/config/remmina
L 1000 1000 /home/lwh/.config/ristretto ../.dot/config/ristretto
L 1000 1000 /home/lwh/.config/rygel.conf ../.dot/config/rygel.conf
L 1000 1000 /home/lwh/.config/screenkey ../.dot/config/screenkey
L 1000 1000 /home/lwh/.config/screenkey.json ../.dot/config/screenkey.json
L 1000 1000 /home/lwh/.config/simple-scan ../.dot/config/simple-scan
L 1000 1000 /home/lwh/.config/sqlitebrowser ../.dot/config/sqlitebrowser
L 1000 1000 /home/lwh/.config/stacer ../.dot/config/stacer
L 1000 1000 /home/lwh/.config/sublime-text-3 ../.dot/config/sublime-text-3
L 1000 1000 /home/lwh/.config/sunshine ../.dot/config/sunshine
L 1000 1000 /home/lwh/.config/syncthing ../.dot/config/syncthing
L 1000 1000 /home/lwh/.config/systemd ../.dot/config/systemd
L 1000 1000 /home/lwh/.config/teamviewer ../.dot/config/teamviewer
L 1000 1000 /home/lwh/.config/terminator ../.dot/config/terminator
L 1000 1000 /home/lwh/.config/tiling-assistant ../.dot/config/tiling-assistant
L 1000 1000 /home/lwh/.config/totem ../.dot/config/totem
L 1000 1000 /home/lwh/.config/transmission ../.dot/config/transmission
L 1000 1000 /home/lwh/.config/update-notifier ../.dot/config/update-notifier
L 1000 1000 /home/lwh/.config/user-dirs.dirs ../.dot/config/user-dirs.dirs
L 1000 1000 /home/lwh/.config/user-dirs.locale ../.dot/config/user-dirs.locale
L 1000 1000 /home/lwh/.config/uv ../.dot/config/uv
L 1000 1000 /home/lwh/.config/vectorcraft ../.dot/config/vectorcraft
L 1000 1000 /home/lwh/.config/viewnior ../.dot/config/viewnior
L 1000 1000 /home/lwh/.config/vivaldi ../.dot/config/vivaldi
L 1000 1000 /home/lwh/.config/vlc ../.dot/config/vlc
L 1000 1000 /home/lwh/.config/vokoscreenNG ../.dot/config/vokoscreenNG
L 1000 1000 /home/lwh/.config/wireplumber ../.dot/config/wireplumber
L 1000 1000 /home/lwh/.config/worksets@blipk.xyz ../.dot/config/worksets@blipk.xyz
L 1000 1000 /home/lwh/.config/xarchiver ../.dot/config/xarchiver
L 1000 1000 /home/lwh/.config/xdg-terminals.list ../.dot/config/xdg-terminals.list
L 1000 1000 /home/lwh/.config/yay ../.dot/config/yay
L 1000 1000 /home/lwh/.config/yelp ../.dot/config/yelp
L 1000 1000 /home/lwh/.config/zed ../.dot/config/zed
L 1000 1000 /home/lwh/.config/xfce4 ../.dot/config/xfce4
L 1000 1000 /home/lwh/.config/Loginized ../.dot/config/Loginized
L 1000 1000 /home/lwh/.config/Meltytech ../.dot/config/Meltytech
L 1000 1000 /home/lwh/.config/Mousepad ../.dot/config/Mousepad
L 1000 1000 /home/lwh/.config/environment.d ../.dot/config/environment.d
L 1000 1000 /home/lwh/.config/eog ../.dot/config/eog
L 1000 1000 /home/lwh/.config/evince ../.dot/config/evince
L 1000 1000 /home/lwh/.config/flameshot ../.dot/config/flameshot
L 1000 1000 /home/lwh/.config/font-manager ../.dot/config/font-manager
L 1000 1000 /home/lwh/.config/fontconfig ../.dot/config/fontconfig
L 1000 1000 /home/lwh/.config/gconf ../.dot/config/gconf
L 1000 1000 /home/lwh/.config/gedit ../.dot/config/gedit
L 1000 1000 /home/lwh/.config/gnome-boxes ../.dot/config/gnome-boxes
L 1000 1000 /home/lwh/.config/gnome-session ../.dot/config/gnome-session
L 1000 1000 /home/lwh/.config/gnome-shell ../.dot/config/gnome-shell
L 1000 1000 /home/lwh/.config/goa-1.0 ../.dot/config/goa-1.0
L 1000 1000 /home/lwh/.config/gprename ../.dot/config/gprename
L 1000 1000 /home/lwh/.config/htop ../.dot/config/htop
L 1000 1000 /home/lwh/.config/libvirt ../.dot/config/libvirt
L 1000 1000 /home/lwh/.config/loginized ../.dot/config/loginized
L 1000 1000 /home/lwh/.config/mailnag ../.dot/config/mailnag
L 1000 1000 /home/lwh/.config/mainline ../.dot/config/mainline
L 1000 1000 /home/lwh/.config/mate ../.dot/config/mate
L 1000 1000 /home/lwh/.config/mc ../.dot/config/mc
L 1000 1000 /home/lwh/.config/menus ../.dot/config/menus
L 1000 1000 /home/lwh/.config/micro ../.dot/config/micro
L 1000 1000 /home/lwh/.config/microsoft-edge ../.dot/config/microsoft-edge
L 1000 1000 /home/lwh/.config/microsoft-edge-beta ../.dot/config/microsoft-edge-beta
L 1000 1000 /home/lwh/.config/microsoft-edge-dev ../.dot/config/microsoft-edge-dev
L 1000 1000 /home/lwh/.config/microsoftedge ../.dot/config/microsoftedge
L 1000 1000 /home/lwh/.config/eden ../.dot/config/yuzu
L 1000 1000 /home/lwh/.config/yuzu ../.dot/config/yuzu
L 1000 1000 /home/lwh/.config/chromium-backup/SingletonLock lwh-main-2576
L 1000 1000 /home/lwh/.config/chromium-backup/SingletonSocket /tmp/org.chromium.Chromium.Kv5637/SingletonSocket
L 1000 1000 /home/lwh/.config/chromium-backup/SingletonCookie 3160080369381760389
L 1000 1000 /home/lwh/.config/chromium /run/user/1000/psd/lwh-chromium
L 1000 1000 /home/lwh/.config/google-chrome-backup/lwh-google-chrome /run/user/1000/psd/lwh-google-chrome
L 1000 1000 /home/lwh/.config/google-chrome /run/user/1000/psd/lwh-google-chrome
L 1000 1000 /home/lwh/Desktop/desktop_flatpak /home/lwh/.local/share/flatpak/exports/share/applications
L 1000 1000 /home/lwh/Desktop/desktop_usr /usr/share/applications
L 1000 1000 /home/lwh/Desktop/autostart /home/lwh/.dot/config/autostart
L 1000 1000 /home/lwh/Desktop/desktop_local /home/lwh/.dot/local_share/applications
L 1000 1000 /home/lwh/Desktop/bin /home/lwh/.dot/local/bin
L 1000 1000 /home/lwh/.mozilla/firefox/de7gnyx1.default /run/user/1000/psd/lwh-firefox-de7gnyx1.default
L 1000 1000 /home/lwh/.mozilla/firefox/nxplkhdt.default-esr-backup/lock 127.0.1.1:+1929
L 1000 1000 /home/lwh/.mozilla/firefox/nxplkhdt.default-esr /run/user/1000/psd/lwh-firefox-nxplkhdt.default-esr
L 1000 1000 /home/lwh/Downloads/Download_phone /home/lwh/phone/Download
L 1000 1000 /home/lwh/Downloads/clipping /home/lwh/Documents/001_lwh/50_inbox/clipping
L 1000 1000 /home/lwh/.npm/_npx/e41f203b7505f1fb/node_modules/.bin/playwright ../playwright/cli.js
L 1000 1000 /home/lwh/.npm/_npx/e41f203b7505f1fb/node_modules/.bin/playwright-core ../playwright-core/cli.js
L 1000 1000 /home/lwh/.wine/dosdevices/c: ../drive_c
L 1000 1000 /home/lwh/.wine/dosdevices/com1 /dev/ttyS0
L 1000 1000 /home/lwh/.wine/dosdevices/com2 /dev/ttyS1
L 1000 1000 /home/lwh/.wine/dosdevices/com3 /dev/ttyS2
L 1000 1000 /home/lwh/.wine/dosdevices/com4 /dev/ttyS3
L 1000 1000 /home/lwh/.wine/dosdevices/z: /
L 1000 1000 /home/lwh/.wine/drive_c/users/lwh/내\ 그림 /home/lwh/Pictures
L 1000 1000 /home/lwh/.wine/drive_c/users/lwh/내\ 문서 /home/lwh/Documents
L 1000 1000 /home/lwh/.wine/drive_c/users/lwh/내\ 비디오 /home/lwh/Videos
L 1000 1000 /home/lwh/.wine/drive_c/users/lwh/내\ 음악 /home/lwh/Music
L 1000 1000 /home/lwh/.wine/drive_c/users/lwh/바탕화면 /home/lwh/Desktop
L 1000 1000 /home/lwh/git/backup/crawl_job/.venv/lib64 lib
L 1000 1000 /home/lwh/git/backup/crawl_job/.venv/bin/python python3
L 1000 1000 /home/lwh/git/backup/crawl_job/.venv/bin/python3 /usr/bin/python3
L 1000 1000 /home/lwh/git/backup/crawl_job/.venv/bin/python3.11 python3
L 1000 1000 /home/lwh/git/backup/crawl_book/.venv/lib64 lib
L 1000 1000 /home/lwh/git/backup/crawl_book/.venv/bin/python python3
L 1000 1000 /home/lwh/git/backup/crawl_book/.venv/bin/python3 /usr/bin/python3
L 1000 1000 /home/lwh/git/backup/crawl_book/.venv/bin/python3.11 python3
L 1000 1000 /home/lwh/git/backup/crawl_work24/.venv/lib64 lib
L 1000 1000 /home/lwh/git/backup/crawl_work24/.venv/bin/python python3
L 1000 1000 /home/lwh/git/backup/crawl_work24/.venv/bin/python3 /usr/bin/python3
L 1000 1000 /home/lwh/git/backup/crawl_work24/.venv/bin/python3.13 python3
L 1000 1000 /home/lwh/git/backup/py_excel/.venv/lib64 lib
L 1000 1000 /home/lwh/git/backup/py_excel/.venv/bin/python python3
L 1000 1000 /home/lwh/git/backup/py_excel/.venv/bin/python3 /usr/bin/python3
L 1000 1000 /home/lwh/git/backup/py_excel/.venv/bin/python3.11 python3
L 1000 1000 /home/lwh/git/my_gemini/.venv/lib64 lib
L 1000 1000 /home/lwh/git/my_gemini/.venv/bin/python3 /usr/bin/python3
L 1000 1000 /home/lwh/git/my_gemini/.venv/bin/python python3
L 1000 1000 /home/lwh/git/my_gemini/.venv/bin/python3.13 python3
L 1000 1000 /home/lwh/git/crawl_burnfit/.venv/lib64 lib
L 1000 1000 /home/lwh/git/crawl_burnfit/.venv/bin/python3 /usr/bin/python3
L 1000 1000 /home/lwh/git/crawl_burnfit/.venv/bin/python python3
L 1000 1000 /home/lwh/git/crawl_burnfit/.venv/bin/python3.13 python3
L 1000 1000 /home/lwh/Pictures /home/lwh/phone/Pictures
L 1000 1000 /home/lwh/Videos /home/lwh/phone/Movies
L 1000 1000 /home/lwh/Documents /home/lwh/phone/Documents
L 1000 1000 /home/lwh/Music /home/lwh/phone/Music
L 1000 1000 /home/lwh/.dot/etc/network/if-down.d/wpasupplicant ../../wpa_supplicant/ifupdown.sh
L 1000 1000 /home/lwh/.dot/etc/network/if-post-down.d/wpasupplicant ../../wpa_supplicant/ifupdown.sh
L 1000 1000 /home/lwh/.dot/etc/network/if-pre-up.d/wpasupplicant ../../wpa_supplicant/ifupdown.sh
L 1000 1000 /home/lwh/.dot/etc/network/if-up.d/wpasupplicant ../../wpa_supplicant/ifupdown.sh
L 1000 1000 /home/lwh/.dot/etc/xdg/systemd/user ../../systemd/user
L 1000 1000 /home/lwh/.dot/config/systemd/user/pipewire-session-manager.service /usr/lib/systemd/user/wireplumber.service
L 1000 1000 /home/lwh/.dot/config/systemd/user/default.target.wants/pipewire-pulse.service /usr/lib/systemd/user/pipewire-pulse.service
L 1000 1000 /home/lwh/.dot/config/systemd/user/default.target.wants/pipewire.service /usr/lib/systemd/user/pipewire.service
L 1000 1000 /home/lwh/.dot/config/systemd/user/default.target.wants/psd.service /usr/lib/systemd/user/psd.service
L 1000 1000 /home/lwh/.dot/config/systemd/user/graphical-session-pre.target.wants/gnome-keyring-daemon.service /usr/lib/systemd/user/gnome-keyring-daemon.service
L 1000 1000 /home/lwh/.dot/config/systemd/user/pipewire.service.wants/wireplumber.service /usr/lib/systemd/user/wireplumber.service
L 1000 1000 /home/lwh/.dot/config/systemd/user/sockets.target.wants/gnome-keyring-daemon.socket /usr/lib/systemd/user/gnome-keyring-daemon.socket
L 1000 1000 /home/lwh/.dot/config/systemd/user/sockets.target.wants/pipewire-pulse.socket /usr/lib/systemd/user/pipewire-pulse.socket
L 1000 1000 /home/lwh/.dot/config/systemd/user/mpris-proxy.service /dev/null
L 1000 1000 /home/lwh/.dot/config/micro/buffers/history ../../../.dot/config/micro/buffers/history
L 1000 1000 /home/lwh/.dot/config/micro/backups/%home%lwh%1201_1649 ../../../.dot/config/micro/backups/%home%lwh%1201_1649
L 1000 1000 /home/lwh/.dot/config/micro/backups/%media%lwh%lwh_backup%etc%os-release ../../../.dot/config/micro/backups/%media%lwh%lwh_backup%etc%os-release
L 1000 1000 /home/lwh/.dot/config/micro/bindings.json ../../.dot/config/micro/bindings.json
L 1000 1000 /home/lwh/.dot/config/micro/settings.json ../../.dot/config/micro/settings.json
L 1000 1000 /home/lwh/.dot/config/evince/accels ../../.dot/config/evince/accels
L 1000 1000 /home/lwh/.dot/config/evince/print-settings ../../.dot/config/evince/print-settings
L 1000 1000 /home/lwh/.dot/config/eza/theme.yml /home/lwh/git/eza-themes/themes/tokyonight.yml
L 1000 1000 /home/lwh/.dot/config/flameshot/flameshot.ini ../../.dot/config/flameshot/flameshot.ini
L 1000 1000 /home/lwh/.dot/config/font-manager/Collections.json ../../.dot/config/font-manager/Collections.json
L 1000 1000 /home/lwh/.dot/config/pulse/b2f66fca22c841d591fedddf9494a0c8-runtime /tmp/pulse-PKdhtXMmr18n
L 1000 1000 /home/lwh/.dot/config/menus/gnome-applications-merged applications-merged
L 1000 1000 /home/lwh/.dot/config/libvirt/storage/autostart/gnome-boxes.xml /home/lwh/.config/libvirt/storage/gnome-boxes.xml
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/01\ Compare\ items /home/lwh/.local/share/nautilus/scripts/Directories\ and\ files/Compare\ items
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/02\ Copy\ filename\ to\ clipboard /home/lwh/.local/share/nautilus/scripts/Clipboard\ operations/Copy\ filename\ to\ clipboard
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/03\ Rename:\ Replace\ gaps\ with\ underscores /home/lwh/.local/share/nautilus/scripts/Rename\ files/Rename:\ Replace\ gaps\ with\ underscores
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/04\ Rename:\ To\ uppercase /home/lwh/.local/share/nautilus/scripts/Rename\ files/Rename:\ To\ uppercase
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/05\ Rename:\ To\ lowercase /home/lwh/.local/share/nautilus/scripts/Rename\ files/Rename:\ To\ lowercase
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/06\ Rename:\ Replace\ gaps\ with\ dashes /home/lwh/.local/share/nautilus/scripts/Rename\ files/Rename:\ Replace\ gaps\ with\ dashes
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/07\ Rename:\ Replace\ gaps\ with\ spaces /home/lwh/.local/share/nautilus/scripts/Rename\ files/Rename:\ Replace\ gaps\ with\ spaces
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/08\ Image:\ Add\ watermark\ \(center\) /home/lwh/.local/share/nautilus/scripts/Image/Image:\ Watermark/Image:\ Add\ watermark\ \(center\)
L 1000 1000 /home/lwh/.dot/local_share/nautilus/scripts/Accessed\ recently/09\ Image:\ Reduce\ \(JPG\,\ 1000kB\ max\) /home/lwh/.local/share/nautilus/scripts/Image/Image:\ Optimize\,\ Reduce/Image:\ Reduce\ \(JPG\,\ 1000kB\ max\)
L 1000 1000 /home/lwh/.dot/local_share/nemo-python/extensions/nemo-gsconnect.py /home/lwh/.local/share/gnome-shell/extensions/gsconnect@andyholmes.github.io/nautilus-gsconnect.py
L 1000 1000 /home/lwh/.dot/local_share/nemo/scripts /home/lwh/.local/share/nautilus/scripts
L 1000 1000 /home/lwh/.AnySign4PC .dot/bash/.AnySign4PC
L 1000 1000 /home/lwh/.ICEauthority .dot/bash/.ICEauthority
L 1000 1000 /home/lwh/.Xauthority .dot/bash/.Xauthority
L 1000 1000 /home/lwh/.android .dot/bash/.android
L 1000 1000 /home/lwh/.ape-1.10 .dot/bash/.ape-1.10
L 1000 1000 /home/lwh/.apport-ignore.xml .dot/bash/.apport-ignore.xml
L 1000 1000 /home/lwh/.bashrc .dot/bash/.bashrc
L 1000 1000 /home/lwh/.bogofilter .dot/bash/.bogofilter
L 1000 1000 /home/lwh/.conkyrc .dot/bash/.conkyrc
L 1000 1000 /home/lwh/.continue .dot/bash/.continue
L 1000 1000 /home/lwh/.cups .dot/bash/.cups
L 1000 1000 /home/lwh/.dmrc .dot/bash/.dmrc
L 1000 1000 /home/lwh/.dotnet .dot/bash/.dotnet
L 1000 1000 /home/lwh/.emulator_console_auth_token .dot/bash/.emulator_console_auth_token
L 1000 1000 /home/lwh/.fdignore .dot/bash/.fdignore
L 1000 1000 /home/lwh/.fontconfig .dot/bash/.fontconfig
L 1000 1000 /home/lwh/.gitconfig .dot/bash/.gitconfig
L 1000 1000 /home/lwh/.gk .dot/bash/.gk
L 1000 1000 /home/lwh/.gnome .dot/bash/.gnome
L 1000 1000 /home/lwh/.gnupg .dot/bash/.gnupg
L 1000 1000 /home/lwh/.imwheelrc .dot/bash/.imwheelrc
L 1000 1000 /home/lwh/.java .dot/bash/.java
L 1000 1000 /home/lwh/.mame .dot/bash/.mame
L 1000 1000 /home/lwh/.mdbhistory .dot/bash/.mdbhistory
L 1000 1000 /home/lwh/.node_repl_history .dot/bash/.node_repl_history
L 1000 1000 /home/lwh/.npki_pkcs11.cnf .dot/bash/.npki_pkcs11.cnf
L 1000 1000 /home/lwh/.obsidian_metadata.toml .dot/bash/.obsidian_metadata.toml
L 1000 1000 /home/lwh/.old_xinitrc .dot/bash/.old_xinitrc
L 1000 1000 /home/lwh/.pam_environment .dot/bash/.pam_environment
L 1000 1000 /home/lwh/.profile .dot/bash/.profile
L 1000 1000 /home/lwh/.putty .dot/bash/.putty
L 1000 1000 /home/lwh/.python_history .dot/bash/.python_history
L 1000 1000 /home/lwh/.redhat .dot/bash/.redhat
L 1000 1000 /home/lwh/.rgignore .dot/bash/.rgignore
L 1000 1000 /home/lwh/.rsync_exclude.txt .dot/bash/.rsync_exclude.txt
L 1000 1000 /home/lwh/.sane .dot/bash/.sane
L 1000 1000 /home/lwh/.softforum .dot/bash/.softforum
L 1000 1000 /home/lwh/.ssr .dot/bash/.ssr
L 1000 1000 /home/lwh/.subversion .dot/bash/.subversion
L 1000 1000 /home/lwh/.sudo_as_admin_successful .dot/bash/.sudo_as_admin_successful
L 1000 1000 /home/lwh/.swp .dot/bash/.swp
L 1000 1000 /home/lwh/.swt .dot/bash/.swt
L 1000 1000 /home/lwh/.themes .dot/bash/.themes
L 1000 1000 /home/lwh/.viminfo .dot/bash/.viminfo
L 1000 1000 /home/lwh/.vimrc .dot/bash/.vimrc
L 1000 1000 /home/lwh/.vp_password.lock .dot/bash/.vp_password.lock
L 1000 1000 /home/lwh/.vscode .dot/bash/.vscode
L 1000 1000 /home/lwh/.vscode-oss .dot/bash/.vscode-oss
L 1000 1000 /home/lwh/.vscode-shared .dot/bash/.vscode-shared
L 1000 1000 /home/lwh/.wget-hsts .dot/bash/.wget-hsts
L 1000 1000 /home/lwh/.xfce4 .dot/bash/.xfce4
L 1000 1000 /home/lwh/.xinputrc .dot/bash/.xinputrc
L 1000 1000 /home/lwh/.xprofile .dot/bash/.xprofile
L 1000 1000 /home/lwh/Templates .dot/bash/Templates
