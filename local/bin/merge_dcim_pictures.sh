#!/usr/bin/env bash
# DCIM 안의 폴더/파일을 Pictures로 병합 이동 (숨김 항목은 제외)
# 사용법: ./merge_dcim.sh [-n]    (-n: 미리보기, 실제 변경 없음)
set -uo pipefail
shopt -s nullglob          # 빈 폴더 처리 (dotglob은 꺼둠 → 숨김 항목 제외)
shopt -u dotglob

SRC="$HOME/phone/DCIM"
DST="$HOME/phone/Pictures"

DRY=0
case "${1:-}" in
    -n) DRY=1 ;;
    "") ;;
    *)  echo "사용법: $0 [-n]" >&2; exit 1 ;;
esac

moved=0
renamed=0
failed=0

exists() { [[ -e "$1" || -L "$1" ]]; }

# 겹치지 않는 이름 만들기: photo.jpg -> photo_1.jpg, photo_2.jpg ...
unique_path() {
    local dir="$1" name="$2" base ext="" i=1
    base="$name"
    if [[ "$name" == ?*.* ]]; then
        base="${name%.*}"
        ext=".${name##*.}"
    fi
    while exists "$dir/${base}_$i$ext"; do
        ((i++))
    done
    printf '%s' "$dir/${base}_$i$ext"
}

merge_dir() {
    local from="$1" to="$2" item name target

    for item in "$from"/*; do
        name="${item##*/}"
        target="$to/$name"

        if [[ -d "$item" && ! -L "$item" ]]; then
            # 폴더: 같은 이름의 '파일'이 있으면 새 이름 사용
            if exists "$target" && [[ ! -d "$target" ]]; then
                target="$(unique_path "$to" "$name")"
            fi
            if ((!DRY)) && ! mkdir -p -- "$target"; then
                ((failed++)); continue
            fi
            merge_dir "$item" "$target"
            # 비었을 때만 삭제됨 (숨김 파일이 있으면 남음)
            ((DRY)) || rmdir -- "$item" 2>/dev/null
        else
            if exists "$target"; then
                target="$(unique_path "$to" "$name")"
                ((renamed++))
            fi
            if ((DRY)); then
                echo "[미리보기] $item -> $target"
                ((moved++))
            else
                mv -n -- "$item" "$target"
                if exists "$item"; then
                    echo "[실패] $item" >&2
                    ((failed++))
                else
                    echo "$item -> $target"
                    ((moved++))
                fi
            fi
        fi
    done
}

[[ -d "$SRC" ]] || { echo "원본 폴더가 없습니다: $SRC" >&2; exit 1; }
((DRY)) || mkdir -p -- "$DST" || exit 1

merge_dir "$SRC" "$DST"

echo "----"
echo "이동: $moved, 이름 변경: $renamed, 실패: $failed"
((failed == 0))
