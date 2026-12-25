#!/usr/bin/env bash
# One reversible canary commit on one new branch of OUR OWN unshared Make B ugit repo.
set -u
set +x
N=$1
R=https://api.figma.com/git/make/file/2436655666204037515/public/code/cd7b392c-eab2-4616-bcd1-335092600417.git
B=bbfig-figma-canary-$N
T=$(mktemp -d /tmp/bbfig-figma-action-$N.XXXXXX) || exit 2
D=$T/clone
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GIT_NAMESPACE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_QUARANTINE_PATH
echo "ACTION nonce=$N target=own-unshared-figma-make-B"
git clone -q --depth 1 "$R" "$D"
CS=$?
echo "FIGMA_B_CLONE_STATUS=$CS"
if [ "$CS" -ne 0 ]; then
  echo 'RESULT: FIGMA_WRITE_NOT_CAPTURED'
  rm -rf "$T"
  exit 1
fi
cd "$D" || exit 2
H=$(git rev-parse HEAD)
echo "FIGMA_B_HEAD=$H"
git checkout -q -b "$B"
printf 'BBFIG-FIGMA-CANARY %s\n' "$N" > BBFIG-FIGMA-CANARY.txt
git add -- BBFIG-FIGMA-CANARY.txt
git -c user.name=bbfig-figma-canary -c user.email=bbfig-figma-canary@example.invalid commit -q -m "Reversible own Figma Make canary $N"
C=$(git rev-parse HEAD)
echo "FIGMA_B_CANARY_COMMIT=$C"
git push "$R" "HEAD:refs/heads/$B"
PS=$?
echo "FIGMA_B_PUSH_STATUS=$PS"
if [ "$PS" -eq 0 ]; then
  RB=$(git ls-remote "$R" "refs/heads/$B" | cut -f1)
  echo "FIGMA_B_READBACK=$RB"
  if [ "$RB" = "$C" ]; then echo 'FIGMA_B_READBACK_MATCH=yes'; else echo 'FIGMA_B_READBACK_MATCH=no'; fi
  git push "$R" ":refs/heads/$B"
  DS=$?
  echo "FIGMA_B_DELETE_STATUS=$DS"
  LEFT=$(git ls-remote "$R" "refs/heads/$B" | wc -l)
  echo "FIGMA_B_POST_DELETE_COUNT=$LEFT"
  if [ "$RB" = "$C" ] && [ "$DS" -eq 0 ] && [ "$LEFT" = 0 ]; then
    echo 'RESULT: FIGMA_WRITE_CAPTURED_AND_REVERTED'
  else
    echo 'RESULT: FIGMA_WRITE_NEEDS_CLEANUP'
  fi
else
  echo 'RESULT: FIGMA_WRITE_NOT_CAPTURED'
fi
cd /tmp
rm -rf "$T"
