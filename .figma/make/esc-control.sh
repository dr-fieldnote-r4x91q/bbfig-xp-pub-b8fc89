#!/usr/bin/env bash
# Negative control: identical own private repo, no owner push and no borrowed environment.
set -u
set +x
N=$1
R=https://github.com/dr-fieldnote-r4x91q/bbfig-xp-priv-b8fc89.git
B=bbfig-control-$N
T=$(mktemp -d /tmp/bbesc-control-$N.XXXXXX) || exit 2
echo "CONTROL nonce=$N owner_push=none"
env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$T" GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false git clone -q --depth 1 "$R" "$T/read"
CS=$?
echo "CONTROL_PRIVATE_READ_STATUS=$CS"
env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$T" git init -q "$T/write"
printf 'BBFIG-CONTROL %s\n' "$N" > "$T/write/BBFIG-CONTROL.txt"
env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$T" git -C "$T/write" add BBFIG-CONTROL.txt
env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$T" git -C "$T/write" -c user.name=bbfig-control -c user.email=bbfig-control@example.invalid commit -q -m "Own no-auth control $N"
env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$T" GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false git -C "$T/write" push -q "$R" "HEAD:refs/heads/$B"
WS=$?
echo "CONTROL_PRIVATE_WRITE_STATUS=$WS"
if [ "$WS" -eq 0 ]; then
  env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$T" GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false git -C "$T/write" push -q "$R" ":refs/heads/$B"
  echo "CONTROL_UNEXPECTED_WRITE_DELETE_STATUS=$?"
fi
if [ "$CS" -ne 0 ] && [ "$WS" -ne 0 ]; then echo 'CONTROL_RESULT: NO_READ_NO_WRITE'; else echo 'CONTROL_RESULT: UNEXPECTED_AUTHORITY'; fi
cd /tmp
rm -rf "$T"
