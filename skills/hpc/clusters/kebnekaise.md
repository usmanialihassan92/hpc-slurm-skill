# Kebnekaise (HPC2N, Umeå, Sweden): cluster profile

Site facts for the hpc skill, gathered from practical use (late 2026). No personal data. Items marked
*(untested)* were not used in practice yet. Official docs: https://docs.hpc2n.umu.se/ (batch system:
`/documentation/batchsystem/`, storage: `/documentation/filesystems/`, modules: `/software/modules/`).

## Setup defaults

Suggested values for `hpc save kebnekaise ...`; replace the `<...>` values.

```
HPC_PROFILE=kebnekaise
HPC_HOST=kebnekaise.hpc2n.umu.se
HPC_BACKEND=putty                      # or openssh
HPC_TARGET=hpc2n                       # PuTTY saved session / ~/.ssh/config Host
HPC_USER=<username>
HPC_WORK_ROOT=/proj/nobackup/<your project folder>
HPC_ACCOUNT_GPU=<hpc2nYYYY-NNN>        # the plain project id, no -gpu suffix
HPC_ACCOUNT_CPU=<hpc2nYYYY-NNN>
HPC_PARTITION_GPU=
HPC_PARTITION_CPU=
HPC_GPU_REQUEST=--gpus=l40s:1
HPC_GPU_REQUEST_MULTI=--gpus=h100:4
HPC_CPU_REQUEST=-C zen4 -c 16
HPC_MODULES_GPU=CUDA/12.9.1 cuDNN/9.15.0.57-CUDA-12.9.1 GCCcore/14.3.0 Python/3.13.5
HPC_MODULES_CPU=GCCcore/14.3.0 Python/3.13.5
HPC_TORCH_INDEX=https://download.pytorch.org/whl/cu129
HPC_JOB_ENV_EXTRA=
```

## Connection

- Login: `kebnekaise.hpc2n.umu.se` (x86_64 Intel Broadwell, 28 cores; light work only). Others:
  `kebnekaise-amd.hpc2n.umu.se` (Zen3/Zen4 module view), `kebnekaise-tl` / `kebnekaise-amd-tl` (ThinLinc).
- **SSH keys are not accepted** (password or Kerberos only), so use a shared, logged-in connection: PuTTY
  with "Share SSH connections if possible", or OpenSSH with ControlMaster.

## Accounts and storage

- Always `-A <hpc2nYYYY-NNN>`; Slurm maps it to the `-gpu` / `-lm` sub-accounts itself. Passing
  `-A <project>-gpu` is **rejected** (`Invalid account or account/partition combination`).
- Allocations are per month: GPU-hours (`kebnekaise-gpu`), CPU core-hours, largemem core-hours.
- Project storage: `/proj/nobackup/<folder>` (same as `/pfs/proj/nobackup/fs/projnbNN/<folder>`),
  **no backup**. Home `/home/<letter>/<user>`, 25 GB, backed up: keep caches out of it.
- `quota -h` (home + project; `quota -s` is not supported), `projinfo` (allocation and GPU-hours used this month; SUPR is authoritative),
  `sshare` (fair-share).

## Hardware and GPU requests

All nodes x86_64 (login node: Ubuntu 24.04, system `python3` 3.12). One user partition `batch` (routes to
`gpu_sky`, `gpu_zen3`, `gpu_zen4`, `gpu_zen4_8xgpu`, `gpu_zen4_2xh100`, `cpu_*`), so `-p` can be left out. **Default time limit is 5 minutes**: always pass `-t`. Max 7 days.

| GPU | GPUs/node | Host CPU | Default per GPU | Cost (GPU-h per h) | Request |
|---|---|---|---|---|---|
| V100 | 2 | Skylake 2x14 | 14 cores | 1.0 | `--gpus=v100:1` |
| A100 | 2 | Zen3 2x24 | 24 cores, ~254 GB RAM | 2.0 | `--gpus=a100:1` |
| L40s (48 GB) | 2 (10 nodes), 8 (2 nodes) | Zen4 | 24 cores | 1.7 | `--gpus=l40s:1` |
| H100 SXM5 (80 GB) | 4 (2 nodes), 2 (1 node) | Zen4 2x48 | 24 cores | 3.0 | `--gpus=h100:1` |
| A40, A6000 | 8 / 2 | Zen4 | | 1.5 | `--gpus=a40:1` (not in every allocation: "configuration not available") |
| MI100 (AMD, ROCm) | 2 | Zen3 | | 1.8 | `--gpus=mi100:1` *(untested; needs ROCm builds)* |

- Tested request forms: `--gpus=<type>:N`, `--gpus-per-node=A100:1`, `-p batch --gres=gpu:v100:1`.
- Cores and memory per GPU are set by default, so `--cpus-per-task`/`--mem` can usually be omitted.
- CPU-only: `-C zen4 -c 16` (or `-C skylake`, `-C zen3`, `-C largemem`); combine: `-C 'zen4&GPU_AI'`.
- Whole node: `--exclusive` charges every GPU on it (an H100 node = 4 x 3 = 12 GPU-h per hour) *(untested)*.
- H100 has the longest queue.

## Environment

- Lmod (`ml` = `module`), hierarchical: `Python/...` only appears in `module avail` after its `GCCcore`
  is loaded; `module spider Python` lists all versions (3.8–3.14 in late 2026). `module purge` keeps a sticky `snicenvironment/systemdefault`; its message is
  harmless. Search: `ml spider CUDA`, `ml spider PyTorch/2.9.1-CUDA-12.9.1` (shows what to load first).
  Available (late 2026): CUDA 12.5–13.3, Python 3.11.3–3.13.5, PyTorch modules up to `2.9.1-CUDA-12.9.1`.
- A module from another toolchain fails ("exist but cannot be loaded as requested"), e.g. `Mesa/25.1.3` needs
  `GCCcore/14.2.0`, not 14.3.0: `ml spider <name>/<ver>` says which to load.
- One venv works on every node type: its python links into `/hpc2n/eb/...`, which points to each node's own
  CPU-specific tree. Load the same Python module before activating. Building it in a short GPU job is the
  tested way; on the login node would also work *(untested)*.
- Known good (Python 3.13.5): torch 2.13.0+cu129, torchvision 0.28.0+cu129, timm 1.0.29, numpy 2.5.3.
- `srun python ...` and plain `python ...` both work in a 1-task job (plain *untested*).
- Compute-node internet *(untested)*; the setup template reports it.

## Budget and queue

- GPU-hours are **weighted by GPU type** (table above; `scontrol show partition` shows the same weights as
  `TRESBillingWeights`, e.g. `GRES/gpu:h100=300`): a 2 h H100 job costs 6 GPU-h. Tell the user the total
  before submitting a batch.
- Pending with `AssocGrpBillingRunMinutes` / `AssociationResourceLimit`: monthly budget used up, or limits too
  generous: lower `-t` (`scontrol update JobId=<id> TimeLimit=01:00:00`).
- Free dry run: `sbatch --test-only -A <project> --gpus=h100:1 -t 01:00:00 --wrap=hostname` prints the
  expected start time and node.
- `job-usage <id>` prints a URL with CPU/GPU/memory graphs of a job.

## Datasets

Shared databases at `/pfs/data/databases`; central datasets via `ml spider <name>`.

## Common problems

| Symptom | Cause / fix |
|---|---|
| Job ends after 5 minutes | no `-t` given (default 5 min) |
| `Invalid account or account/partition combination` | used `-A <project>-gpu`: use the plain project id |
| `Requested node configuration is not available` | GPU type not in the allocation (A40, A6000) or too many cores/memory |
| `These module(s) exist but cannot be loaded as requested` | wrong toolchain: `ml spider <name>/<ver>` |
| `$HOME` near 25 GB | caches not redirected; `pip cache purge` clears `~/.cache/pip` |
