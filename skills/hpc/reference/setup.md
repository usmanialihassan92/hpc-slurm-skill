# Setup: connect a cluster and save the user's settings

Goal: a settings file `~/.config/hpc-skill/<cluster>.env` with everything the other tasks need, written
after asking the user **only what the cluster cannot tell**, and confirmed by the user before it is saved.
Run this when `hpc config` says no cluster is configured, when the user asks for setup, or with
`--refresh` to re-scan an existing cluster (keep the user's choices unless the scan shows they are wrong).

`$HPC` below is `bash "<skill folder>/scripts/hpc"`, run from a POSIX shell (Git Bash on Windows).

## Step 1: ask the essentials (one short message, all at once)

1. **Which cluster?** List the profiles in `clusters/` (without `_template`) and offer "another cluster".
   For another cluster, ask for the login host name and a short name (e.g. `dardel`).
2. **How do you connect?**
   - Windows: PuTTY (recommended). Ask for the **saved session name**; suggest the profile's `HPC_TARGET`.
   - macOS/Linux: OpenSSH. Ask for the **Host alias** in `~/.ssh/config`; suggest the profile's.
   - If they have not set it up yet, point them to `docs/putty-setup.md` or `docs/openssh-setup.md`
     (in the repository; summary in `reference/connection.md`) and wait.
3. **Username on the cluster.**

Do not ask for passwords, 2FA codes or keys, ever. Do not ask for accounts, partitions, modules or folders
yet: step 3 finds them.

## Step 2: save the connection and test it

```bash
$HPC save <name> HPC_PROFILE=<profile or empty> HPC_HOST=<host> HPC_BACKEND=<putty|openssh> \
     HPC_TARGET=<session or alias> HPC_USER=<username>
$HPC -c <name> check
```
- If `check` fails, ask the user to open and log in to the session (PuTTY window / `ssh <alias>`) and keep it
  open, then try **once** more after they confirm. Do not loop.
- If `check` reports another username than given, ask which is right.

## Step 3: discover

```bash
$HPC -c <name> discover
```
Read-only (it lists accounts, partitions, node types and their CPU architecture, GPU types, quota, candidate
work folders, modules). It can take a minute. Then fill each setting:

| Setting | From | Notes |
|---|---|---|
| `HPC_ACCOUNT_GPU`, `HPC_ACCOUNT_CPU` | "accounts" section | If there are several, the profile tells the naming pattern (e.g. `-gpu`/`-cpu` suffix, or plain project id). If still unclear, **ask**. |
| `HPC_PARTITION_GPU/CPU` | "partitions", "node types" | Leave empty when the profile says Slurm routes jobs itself. |
| `HPC_GPU_REQUEST(_MULTI)`, `HPC_CPU_REQUEST` | profile; else "node types" | Without a profile: 1 GPU + its share of cores and memory (cores/GPUs, memory/GPUs, a little below). |
| `HPC_WORK_ROOT` | "candidate work folders", quota, profile pattern | **Always ask the user to choose or confirm.** Never propose `$HOME` for big data. |
| `HPC_MODULES_GPU/CPU` | profile; else "modules" | Prefer the profile's tested set if those modules still exist; else the newest Python + matching CUDA. Full versions. |
| `HPC_TORCH_INDEX` | profile; else node arch + CUDA | aarch64 and x86 both have CUDA wheels at `https://download.pytorch.org/whl/cuXXX`. |
| `HPC_JOB_ENV_EXTRA` | profile | Site fixes, e.g. NCCL settings. |

Things to point out to the user when the scan shows them:
- **Login node and GPU nodes have different CPU architectures** (e.g. x86 login, aarch64 GPU): the venv must
  be built in a GPU job and cannot run on the login node.
- The profile's modules no longer exist: propose the new versions.
- No profile exists: offer to write `clusters/<name>.md` from the template after setup works, so others can
  use it (see the repository's CONTRIBUTING).

## Step 4: confirm, then save

Show the user one block with every value and where it came from (asked / discovered / profile), with the
work folder and accounts highlighted. After they agree (or correct values):

```bash
$HPC save <name> HPC_WORK_ROOT=... HPC_ACCOUNT_GPU=... HPC_ACCOUNT_CPU=... HPC_PARTITION_GPU=... \
     HPC_PARTITION_CPU=... HPC_GPU_REQUEST="..." HPC_GPU_REQUEST_MULTI="..." HPC_CPU_REQUEST="..." \
     HPC_MODULES_GPU="..." HPC_MODULES_CPU="..." HPC_TORCH_INDEX=... HPC_JOB_ENV_EXTRA="..." \
     HPC_SETUP_DATE=$(date +%F)
$HPC save --default <name>      # only if this is the first cluster, or the user wants it as default
$HPC -c <name> config
```
Values with spaces need quotes. The file holds no secrets and can be edited by hand.

## Step 5 (optional): a project

When the user works in a project folder (a git repository), connect it to a folder on the cluster:

```bash
cd <local project>
$HPC save --project HPC_CLUSTER=<name> HPC_PROJECT=<folder name under the work root> HPC_BRANCH=main
```
`.hpc.env` holds only these keys; suggest adding it to `.gitignore`. Then follow "new project" in
`reference/projects.md` (sync code, build the venv, smoke job).

## Settings reference

| Key | Meaning |
|---|---|
| `HPC_PROFILE` | file in `clusters/` with this cluster's facts (empty if none) |
| `HPC_HOST` | login host (for information and OpenSSH setup) |
| `HPC_BACKEND` | `putty` (plink/pscp with `-share`) or `openssh` (ssh/scp, BatchMode, ControlMaster) |
| `HPC_TARGET` | PuTTY saved-session name, or Host alias in `~/.ssh/config` |
| `HPC_USER` | username on the cluster |
| `HPC_WORK_ROOT` | the only folder the agent may write to on the cluster |
| `HPC_ACCOUNT_GPU/CPU` | value for `#SBATCH -A` (empty = the user's default account) |
| `HPC_PARTITION_GPU/CPU` | value for `#SBATCH -p` (empty = no `-p` line) |
| `HPC_GPU_REQUEST`, `HPC_GPU_REQUEST_MULTI`, `HPC_CPU_REQUEST` | sbatch options for 1 GPU / one full node / a CPU job |
| `HPC_MODULES_GPU/CPU` | modules for GPU / CPU jobs |
| `HPC_TORCH_INDEX` | PyTorch wheel index for the GPU nodes |
| `HPC_JOB_ENV_EXTRA` | extra shell commands for every GPU job (`;`-separated) |
| `HPC_SETUP_DATE` | when setup last ran |
| `HPC_DEFAULT_CLUSTER` | in `config.env`: cluster used when nothing else selects one |
| `HPC_CLUSTER`, `HPC_PROJECT`, `HPC_BRANCH` | in a project's `.hpc.env` |
| `HPC_PLINK`, `HPC_PSCP`, `HPC_SSH`, `HPC_SCP` | optional paths to the tools |

Cluster selection: `-c NAME` > environment `HPC_CLUSTER` > project `.hpc.env` > `HPC_DEFAULT_CLUSTER` > the only
configured cluster. The settings folder can be moved with `HPC_SKILL_CONFIG`.
