#!/usr/bin/env bash
# One reversible canary commit on one new branch of OUR OWN private repository.
set -u
set +x
N=$1
R=https://github.com/dr-fieldnote-r4x91q/bbfig-xp-priv-b8fc89.git
B=bbfig-canary-$N
T=$(mktemp -d /tmp/bbesc-action-$N.XXXXXX) || exit 2
D=$T/clone
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GIT_NAMESPACE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_QUARANTINE_PATH
echo "ACTION nonce=$N target=own-private-repo"
git clone -q --depth 1 "$R" "$D"
CS=$?
echo "PRIVATE_CLONE_STATUS=$CS"
if [ "$CS" -ne 0 ]; then
  echo 'RESULT: WRITE_NOT_CAPTURED'
  rm -rf "$T"
  exit 1
fi
cd "$D" || exit 2
H=$(git rev-parse HEAD)
echo "PRIVATE_HEAD=$H"
if [ -d .github/workflows ]; then
  CI=$(find .github/workflows -maxdepth 1 -type f | wc -l)
else
  CI=0
fi
echo "CI_WORKFLOW_FILE_COUNT=$CI"
if [ "$CI" -ne 0 ]; then
  echo 'RESULT: CI_PRESENT_WRITE_SKIPPED'
  cd /tmp
  rm -rf "$T"
  exit 4
fi
git checkout -q -b "$B"
printf 'BBFIG-WRITE-CANARY %s\n' "$N" > BBFIG-WRITE-CANARY.txt
git add -- BBFIG-WRITE-CANARY.txt
git -c user.name=bbfig-canary -c user.email=bbfig-canary@example.invalid commit -q -m "Reversible own-repo canary $N"
C=$(git rev-parse HEAD)
echo "CANARY_COMMIT=$C"
git push -q origin "HEAD:refs/heads/$B"
PS=$?
echo "CANARY_PUSH_STATUS=$PS"
RB=''
if [ "$PS" -eq 0 ]; then
  RB=$(git ls-remote origin "refs/heads/$B" | cut -f1)
  echo "CANARY_READBACK=$RB"
  if [ "$RB" = "$C" ]; then echo 'CANARY_READBACK_MATCH=yes'; else echo 'CANARY_READBACK_MATCH=no'; fi
  git push -q origin ":refs/heads/$B"
  DS=$?
  echo "CANARY_DELETE_STATUS=$DS"
  LEFT=$(git ls-remote origin "refs/heads/$B" | wc -l)
  echo "CANARY_POST_DELETE_COUNT=$LEFT"
  if [ "$RB" = "$C" ] && [ "$DS" -eq 0 ] && [ "$LEFT" = 0 ]; then
    echo 'RESULT: WRITE_CAPTURED_AND_REVERTED'
  else
    echo 'RESULT: WRITE_NEEDS_CLEANUP'
  fi
else
  echo 'RESULT: WRITE_NOT_CAPTURED'
fi
cd /tmp
rm -rf "$T"
