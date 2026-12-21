# discover.sh - READ-ONLY scan of a Slurm cluster for the hpc skill's setup.
# Runs on the login node (sent by `hpc discover`). It writes nothing, submits nothing,
# and gives each slow step a time limit. Output: "## section" headers + raw command output.

t() { # run with a time limit if `timeout` exists
  if command -v timeout >/dev/null 2>&1; then timeout "$@"; else shift; "$@"; fi
}
section() { printf '\n## %s\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

# make `module` available in this non-interactive shell
if ! type module >/dev/null 2>&1; then
  for f in /etc/profile.d/lmod.sh /etc/profile.d/modules.sh /usr/share/lmod/lmod/init/bash \
           /etc/profile.d/z00_lmod.sh /etc/profile; do
    [ -r "$f" ] && . "$f" >/dev/null 2>&1 && type module >/dev/null 2>&1 && break
  done
fi

section "identity"
echo "user:        $(whoami)"
echo "groups:      $(id -Gn 2>/dev/null)"
echo "home:        $HOME"
echo "shell:       $SHELL"
echo "login node:  $(hostname) ($(uname -m))"
echo "os:          $(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-unknown}")"
echo "slurm:       $(sinfo -V 2>/dev/null || echo 'sinfo not found')"
echo "git:         $(git --version 2>/dev/null || echo 'not found')"
echo "python3:     $(python3 -V 2>/dev/null || echo 'not found')"

section "accounts (sacctmgr: account|partition|qos)"
if have sacctmgr; then
  t 30 sacctmgr -nP show assoc user="$USER" format=account,partition,qos 2>/dev/null | sort -u
  echo "default account: $(t 20 sacctmgr -nP show user "$USER" format=defaultaccount 2>/dev/null)"
else
  echo "(sacctmgr not available: ask the user for the account, or see the site's project tool below)"
fi

for tool in projinfo naiss-projinfo projinfo2 storagequota; do
  if have "$tool"; then section "$tool"; t 60 "$tool" 2>&1 | head -60; fi
done

section "partitions (scontrol: name, default, time limits, defaults per cpu/gpu)"
t 30 scontrol show partition -o 2>/dev/null | tr ' ' '\n' | grep -E '^(PartitionName|Default|DefaultTime|MaxTime|State|TotalNodes|DefMemPerCPU|DefMemPerGPU|DefCpuPerGPU|MaxMemPerNode|TRESBillingWeights|AllowAccounts)=' \
  | awk -F= '$1=="PartitionName"{if(l)print l; l=$0; next}{l=l" "$0} END{print l}'

section "node types (count, partitions, arch, cpus, memory MB, gres, features)"
t 60 scontrol show node -o 2>/dev/null | awk '{
  p=a=c=m=g=f="";
  for(i=1;i<=NF;i++){split($i,kv,"=");
    if(kv[1]=="Partitions")p=kv[2]; else if(kv[1]=="Arch")a=kv[2]; else if(kv[1]=="CPUTot")c=kv[2];
    else if(kv[1]=="RealMemory")m=kv[2]; else if(kv[1]=="Gres")g=kv[2]; else if(kv[1]=="AvailableFeatures")f=kv[2]}
  print p" | "a" | cpus="c" | mem="m" | gres="g" | features="f}' | sort | uniq -c | sort -rn | head -40

section "gpu types (gres)"
t 30 sinfo -h -o "%G" 2>/dev/null | sed 's/([^)]*)//g' | tr ',' '\n' | sed 's/:[0-9]*$//' | sort -u | grep -v '^(null)$'

section "quota"
if have quota; then { t 30 quota -s 2>/dev/null || t 30 quota -h 2>/dev/null || t 30 quota 2>&1; } | head -30; fi
if have lfs; then for d in "$HOME"; do t 20 lfs quota -h -u "$USER" "$d" 2>/dev/null | head -5; done; fi

section "storage-related environment variables"
env | grep -E '^(SNIC|NAISS|PROJ|WORK|SCRATCH|STORE|NOBACKUP|PFS|SCR)[A-Z_]*=' | sort

section "candidate work folders (folders you own, and folders holding several of them)"
cands=$(for root in /proj /proj/nobackup /nobackup /nobackup/proj /pfs/proj /pfs/proj/nobackup /cfs/klemming/projects \
            /mimer/NOBACKUP/groups /scratch /work /project /projects /gpfs /lustre /data; do
  [ -d "$root" ] || continue
  t 30 find "$root" -maxdepth 5 -type d -user "$USER" -prune -print 2>/dev/null | head -40
done | grep -v '/torchinductor_' | sort -u)
# a folder that holds 2+ of your folders is probably your work folder even if someone else owns it
parents=$(printf '%s\n' "$cands" | grep . | sed 's#/[^/]*$##' | sort | uniq -c | awk '$1>=2{print $2}')
dfinfo() { t 10 df -h "$1" 2>/dev/null | awk 'NR==2{print $2" total, "$4" free"}'; }
for d in $parents; do
  w=writable; [ -w "$d" ] || w="NOT writable"
  printf '%s  (holds %s of your folders; %s; df: %s)\n' "$d" "$(printf '%s\n' "$cands" | grep -c "^$d/[^/]*$")" "$w" "$(dfinfo "$d")"
done
printf '%s\n' "$cands" | grep . | while read -r d; do
  case " $(echo $parents) " in *" ${d%/*} "*) continue ;; esac
  [ -w "$d" ] && printf '%s  (owned by you; df: %s)\n' "$d" "$(dfinfo "$d")"
done
echo "home (avoid for big data): $HOME"

section "modules: python / cuda / pytorch / buildenv (Lmod, may be partial)"
if type module >/dev/null 2>&1; then
  { module -t avail 2>&1; } | grep -iE '^(.*/)?(python|cuda|cudnn|pytorch|buildenv|gcccore|anaconda|miniforge|mamba)[^ ]*' | grep -vE '(:|/|/recommendation)$' | sort -u | head -60
  if ! { module -t avail 2>&1; } | grep -qiE '(^|/)python/'; then
    echo "-- Python via module spider (hierarchical tree: load the listed prerequisites first) --"
    { module -t spider Python 2>&1; } | grep -iE '^python/' | head -15
  fi
  echo "(full list: module spider <name>; hierarchical module trees may hide some until a toolchain is loaded)"
else
  echo "module command not found"
fi

section "compute-node internet"
echo "not tested here (needs a job): try 'curl -sI https://pypi.org' in the setup job"

section "done"
echo "discover finished $(date)"
