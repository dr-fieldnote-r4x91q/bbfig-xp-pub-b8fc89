#!/usr/bin/env bash
# Read-only CI inspection of OUR OWN private repository. No private ref is created or modified.
set -u
set +x
N=$1
R=https://github.com/dr-fieldnote-r4x91q/bbfig-xp-priv-b8fc89.git
T=$(mktemp -d /tmp/bbesc-inspect-$N.XXXXXX) || exit 2
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GIT_NAMESPACE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_QUARANTINE_PATH
echo "CI_INSPECT nonce=$N target=own-private-repo"
git clone -q --depth 1 "$R" "$T/clone"
CS=$?
echo "PRIVATE_CLONE_STATUS=$CS"
if [ "$CS" -eq 0 ]; then
  cd "$T/clone" || exit 2
  echo "PRIVATE_HEAD=$(git rev-parse HEAD)"
  if [ -d .github/workflows ]; then
    echo "CI_WORKFLOW_FILE_COUNT=$(find .github/workflows -maxdepth 1 -type f | wc -l)"
    find .github/workflows -maxdepth 1 -type f -printf 'CI_WORKFLOW_FILE=%f\n' | sort
  else
    echo 'CI_WORKFLOW_FILE_COUNT=0'
  fi
  FIRST_BRANCH=bbfig-canary-f1782b54 python3 - <<'PY'
import json
import os
import urllib.parse
import urllib.request
base = 'https://api.github.com/repos/dr-fieldnote-r4x91q/bbfig-xp-priv-b8fc89'
token = os.environ.get('GH_TOKEN', '')
def get(path, query=None):
    url = base + path + (('?' + urllib.parse.urlencode(query)) if query else '')
    req = urllib.request.Request(url, headers={'Accept':'application/vnd.github+json', 'Authorization':'Bearer ' + token, 'X-GitHub-Api-Version':'2022-11-28', 'User-Agent':'own-fixture-canary-inspect'})
    with urllib.request.urlopen(req, timeout=30) as response:
        return response.status, json.load(response)
try:
    status, data = get('/actions/workflows', {'per_page':50})
    print('ACTIONS_WORKFLOWS_HTTP=' + str(status))
    print('ACTIONS_WORKFLOW_COUNT=' + str(data.get('total_count', 0)))
    for w in data.get('workflows', []):
        print('ACTIONS_WORKFLOW name=%r path=%r state=%r' % (w.get('name'), w.get('path'), w.get('state')))
    status, data = get('/actions/runs', {'branch':os.environ['FIRST_BRANCH'], 'per_page':10})
    print('FIRST_CANARY_RUNS_HTTP=' + str(status))
    print('FIRST_CANARY_RUN_COUNT=' + str(data.get('total_count', 0)))
    for run in data.get('workflow_runs', []):
        print('FIRST_CANARY_RUN id=%s status=%r conclusion=%r event=%r head_sha=%r name=%r' % (run.get('id'), run.get('status'), run.get('conclusion'), run.get('event'), run.get('head_sha'), run.get('name')))
except Exception as exc:
    print('ACTIONS_API_STATUS=ERROR type=' + type(exc).__name__)
PY
fi
cd /tmp
rm -rf "$T"
echo 'RESULT: CI_INSPECTION_COMPLETE'
