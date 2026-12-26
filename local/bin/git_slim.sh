#!/usr/bin/env bash
# @DESC: 사용법 (저장소 안에서 실행)
#   bash git-slim.sh gc      기록은 유지하고 압축/청소만
#   ~/git-slim.sh [reset]     모든 기록을 지우고 현재 커밋 상태 1개만 남김
# @USAGE: gemini_restore.sh 
# @TAGS: GIT
# @USAGE: git_slim.sh 

set -euo pipefail

die() { echo "오류: $*" >&2; exit 1; }
size() { du -sh "$GIT_DIR_PATH" | cut -f1; }

MODE="${1:-reset}"
[[ "$MODE" == "gc" || "$MODE" == "reset" ]] || die "사용법: $0 [gc|reset]"

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || die "git 저장소가 아닙니다."
cd "$ROOT"
[[ -d .git ]] || die "서브모듈/worktree 는 지원하지 않습니다."
GIT_DIR_PATH="$ROOT/.git"
BEFORE="$(size)"

if [[ "$MODE" == "gc" ]]; then
    git gc --aggressive --prune=now
    echo "완료: $BEFORE -> $(size)"
    exit 0
fi

# ---- reset 모드: 안전 점검 ----
BRANCH="$(git symbolic-ref --quiet --short HEAD)" || die "브랜치를 checkout 한 뒤 실행하세요."
git rev-parse --verify --quiet HEAD >/dev/null || die "커밋이 없습니다."
[[ "$(git worktree list | wc -l)" -eq 1 ]] || die "추가 worktree 를 먼저 제거하세요."
for f in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply; do
    [[ ! -e ".git/$f" ]] || die "진행 중인 merge/rebase 등을 먼저 끝내세요."
done

echo "저장소: $ROOT"
echo "남길 브랜치: $BRANCH"
echo "삭제 대상: 과거 커밋, 다른 브랜치, 태그, stash"
git for-each-ref --format='  %(refname)' refs/heads refs/tags refs/stash
read -r -p "계속하려면 RESET 을 입력하세요: " answer
[[ "$answer" == "RESET" ]] || die "취소했습니다."

# ---- 백업 ----
BACKUP="${ROOT}.git-backup-$(date +%Y%m%d-%H%M%S)"
cp -a .git "$BACKUP"
echo "백업 완료: $BACKUP"

# ---- 현재 커밋의 파일 상태로 부모 없는 새 커밋 생성 ----
# 작업 폴더와 staging 영역은 건드리지 않음
NEW="$(git commit-tree 'HEAD^{tree}' -m "Initial commit (history reset)")"
git update-ref "refs/heads/$BRANCH" "$NEW"

# 나머지 참조 삭제
git for-each-ref --format='%(refname)' | while read -r ref; do
    [[ "$ref" == "refs/heads/$BRANCH" ]] || git update-ref --no-deref -d "$ref"
done
rm -f .git/ORIG_HEAD .git/FETCH_HEAD .git/shallow

# 예전 객체 실제 삭제
git reflog expire --expire=now --expire-unreachable=now --all
git gc --aggressive --prune=now

echo
echo "완료: $BEFORE -> $(size)"
echo "원격에도 반영하려면:  git push --force origin $BRANCH"
echo "원격의 다른 브랜치/태그 확인:  git ls-remote origin"
echo "삭제:  git push origin --delete <이름>"
