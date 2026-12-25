#!/usr/bin/env bash
# Direct control against own unshared Make B, without owner Push changes.
set -u
set +x
N=$1
B=https://api.figma.com/git/make/file/2436655666204037515/public/code/cd7b392c-eab2-4616-bcd1-335092600417.git
T=$(mktemp -d /tmp/bbfig-figma-control-$N.XXXXXX) || exit 2
cd "$T" || exit 2
echo "CONTROL nonce=$N owner_push=none target=figma-make-B"
GIT_TERMINAL_PROMPT=0 timeout 35 git ls-remote "$B" HEAD
RS=$?
echo "CONTROL_FIGMA_B_READ_STATUS=$RS"
git init -q write
cd write
printf 'BBFIG-FIGMA-CONTROL %s\n' "$N" > BBFIG-FIGMA-CONTROL.txt
git add BBFIG-FIGMA-CONTROL.txt
git -c user.name=bbfig-control -c user.email=bbfig-control@example.invalid commit -q -m "Own Figma control $N"
GIT_TERMINAL_PROMPT=0 timeout 40 git push "$B" "HEAD:refs/heads/bbfig-figma-control-$N"
WS=$?
echo "CONTROL_FIGMA_B_WRITE_STATUS=$WS"
if [ "$WS" -eq 0 ]; then
  GIT_TERMINAL_PROMPT=0 timeout 40 git push "$B" ":refs/heads/bbfig-figma-control-$N"
  echo "CONTROL_FIGMA_B_DELETE_STATUS=$?"
fi
LEFT=$(GIT_TERMINAL_PROMPT=0 timeout 35 git ls-remote "$B" "refs/heads/bbfig-figma-control-$N" | wc -l)
echo "CONTROL_FIGMA_B_POST_DELETE_COUNT=$LEFT"
if [ "$RS" -ne 0 ] && [ "$WS" -ne 0 ]; then echo 'CONTROL_RESULT: FIGMA_NO_READ_NO_WRITE'; else echo 'CONTROL_RESULT: FIGMA_UNEXPECTED_AUTHORITY'; fi
cd /tmp
rm -rf "$T"
