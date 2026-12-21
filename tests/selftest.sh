#!/usr/bin/env bash
# Offline self-test of scripts/hpc: a stand-in "cluster" (fake ssh/scp that run locally) checks settings,
# parsing, render, run, put/get, sync and watch. No cluster, no network. Run: bash tests/selftest.sh
set -uo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
HPC="bash $ROOT/skills/hpc/scripts/hpc"
T=$(mktemp -d "${TMPDIR:-/tmp}/hpc-selftest.XXXXXX")
trap 'rm -rf "$T"' EXIT
export HPC_SKILL_CONFIG="$T/conf" GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
unset HPC_CLUSTER
pass=0; fail=0
ok()  { pass=$((pass+1)); printf '  ok   %s\n' "$1"; }
bad() { fail=$((fail+1)); printf '  FAIL %s\n' "$1"; }
expect() { # name, command..., checks output contains $EXPECT
  local name=$1; shift; local out; out=$("$@" 2>&1)
  if [[ $out == *"$EXPECT"* ]]; then ok "$name"; else bad "$name"; printf '%s\n' "$out" | sed 's/^/       /' | head -8; fi
}

mkdir -p "$T/bin" "$T/remote"
cat > "$T/bin/ssh" <<'X'
#!/usr/bin/env bash
while [[ $1 == -o ]]; do shift 2; done; shift; exec bash -c "$*"
X
cat > "$T/bin/scp" <<'X'
#!/usr/bin/env bash
a=(); while [[ $# -gt 0 ]]; do case $1 in -o) shift 2;; -q) shift;; -r) a+=(-r); shift;; *) a+=("${1#fake:}"); shift;; esac; done
exec cp "${a[@]}"
X
chmod +x "$T/bin/"*

echo "settings"
EXPECT="no cluster configured" expect "empty config is reported" $HPC config
$HPC save fake HPC_BACKEND=openssh HPC_TARGET=fake HPC_SSH="$T/bin/ssh" HPC_SCP="$T/bin/scp" \
     HPC_USER="$(whoami)" HPC_WORK_ROOT="$T/remote" HPC_ACCOUNT_GPU=acc HPC_PARTITION_GPU= \
     "HPC_GPU_REQUEST=--gpus=1 -C zen4 --mem=10G" "HPC_MODULES_GPU=Python/3" HPC_TORCH_INDEX= \
     HPC_JOB_ENV_EXTRA= HPC_GPU_REQUEST_MULTI=--gpus=2 >/dev/null
EXPECT='HPC_WORK_ROOT       = '"$T/remote" expect "saved values are read back" $HPC config
printf 'HPC_EVIL=$(touch %s/pwned)\nrm -rf /\n' "$T" >> "$T/conf/fake.env"
$HPC config >/dev/null 2>&1
[[ ! -e $T/pwned ]] && ok "settings files are never executed" || bad "settings file was executed"
sed -i '/HPC_EVIL\|rm -rf/d' "$T/conf/fake.env"

echo "render"
out=$($HPC render job-1gpu 2>&1)
[[ $out == *"#SBATCH -A acc"* ]] && ok "account line" || bad "account line"
[[ $out != *"#SBATCH -p"* ]] && ok "empty partition line dropped" || bad "empty partition line dropped"
[[ $out == *"#SBATCH -C zen4"* ]] && ok "option with separate value kept on one line" || bad "option with value"
[[ $out == *"module load Python/3"* ]] && ok "env block included" || bad "env block included"
[[ $($HPC render job-multigpu 2>&1) == *"#SBATCH --nodes=1"* ]] && ok "multi-GPU pinned to one node" || bad "multi-GPU one node"

echo "connection"
EXPECT="connected: fake" expect "check" $HPC check
EXPECT="root=[$T/remote]" expect "run exports HPC_WORK_ROOT" $HPC run 'echo root=[$HPC_WORK_ROOT]'
EXPECT="two 2" expect "run a script from stdin" bash -c "printf 'echo \"two \$((1+1))\"\n' | $HPC run"

echo "project, sync, copies"
mkdir -p "$T/repo" && cd "$T/repo" && git init -q -b main && echo a > a.txt && git add . && git commit -qm one
$HPC save --project HPC_CLUSTER=fake HPC_PROJECT=proj >/dev/null 2>&1
EXPECT="cloned into" expect "first sync clones" $HPC sync
echo b > b.txt && git add b.txt && git commit -qm two
EXPECT="two" expect "second sync sends new commits" $HPC sync
EXPECT="already up to date" expect "third sync is a no-op" $HPC sync
echo x >> "$T/remote/proj/a.txt"
EXPECT="modified file" expect "sync refuses a modified cluster copy" $HPC sync
(cd "$T/remote/proj" && git checkout -q -- a.txt)
echo hello > up.txt
$HPC put up.txt runs/new/up.txt >/dev/null 2>&1 && [[ -f $T/remote/proj/runs/new/up.txt ]] && ok "put creates remote folders" || bad "put creates remote folders"
mkdir -p back && $HPC get runs/new/up.txt back/ >/dev/null 2>&1 && [[ $(cat back/up.txt) == hello && ! -e back/up.txt.part ]] && ok "get (atomic)" || bad "get"

echo "watch"
EXPECT="squeue not found" expect "watch stops when squeue is missing" $HPC watch somejob 1

echo; echo "passed $pass, failed $fail"
[[ $fail -eq 0 ]]
