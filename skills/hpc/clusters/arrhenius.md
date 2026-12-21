# Arrhenius (NAISS, Sweden): cluster profile

Site facts for the hpc skill, gathered from practical use (late 2026). No personal data. Items marked
*(untested)* were not used in practice yet. Official docs: https://www.naiss.se/ (Arrhenius user guide).

## Setup defaults

Suggested values for `hpc save arrhenius ...`. Replace the `<...>` values with the user's own, as
setup finds them or the user gives them.

```
HPC_PROFILE=arrhenius
HPC_HOST=login.hpc.arrhenius.naiss.se
HPC_BACKEND=putty                      # or openssh
HPC_TARGET=arrhenius                   # PuTTY saved session / ~/.ssh/config Host
HPC_USER=<username>
HPC_WORK_ROOT=/nobackup/proj/disk/<storage project>/<your folder>
HPC_ACCOUNT_GPU=<naissYYYY-N-NNNN>-gpu
HPC_ACCOUNT_CPU=<naissYYYY-N-NNNN>-cpu
HPC_PARTITION_GPU=gpu
HPC_PARTITION_CPU=cpu
HPC_GPU_REQUEST=--gpus=1 --cpus-per-task=32 --mem=110G
HPC_GPU_REQUEST_MULTI=--gpus=4 --cpus-per-task=128 --mem=400G
HPC_CPU_REQUEST=--cpus-per-task=128 --mem=200G
HPC_MODULES_GPU=GPU/buildenv-gcccuda/2026.03-cu13.0 GPU/Python/3.13.5-bare-gcc-2025b-eb
HPC_MODULES_CPU=Python/3.13.5-bare-gcc-2025b-eb   # x86 tree, seen by discover; not yet used in a job (untested)
HPC_TORCH_INDEX=https://download.pytorch.org/whl/cu128
HPC_JOB_ENV_EXTRA=unset NCCL_NET; export NCCL_NET_PLUGIN=none
```

## Accounts and storage

- Compute time and storage are separate NAISS projects. A compute project gives two Slurm accounts,
  `<project>-gpu` (partition `gpu`) and `<project>-cpu` (partitions `cpu`, `fat`); `#SBATCH -A` must name
  the right one. Old account names from expired projects are rejected.
- Storage projects live under `/nobackup/proj/disk/<storage project>/`; a common layout is one sub-folder
  per person. That folder is the work root: code, venvs, data, runs, logs and all caches go there.
- `$HOME` is small (30 GiB): redirect pip/HF/torch/triton caches and `TMPDIR` (the templates do).
- List accounts: `sacctmgr show assoc user=$USER format=account%30,partition,grptres%40` (the default
  account is a null account, so `-A` is required). `projinfo` shows projects and hours used,
  `storagequota` home and project storage use; membership of a storage project shows as group
  `pg_<storage project>`.

## Hardware

| Nodes | Spec | Request per job |
|---|---|---|
| GPU (`gpu`) | 4x NVIDIA GH200 120 GB per node, **aarch64**, 288 Grace cores (72 per GPU), ~410 GB usable RAM | 1 GPU: `--gpus=1 --cpus-per-task=32 --mem=110G`; 4 GPUs: `--gpus=4 --cpus-per-task=128 --mem=400G` (440G+ is rejected) |
| CPU (`cpu`, `fat`) | x86_64, 2x AMD EPYC 9755 (2x128 cores) | `--cpus-per-task=128 --mem=200G` |
| Login node | **x86_64** (AlmaLinux 9), system `python3` 3.9 | light work only; cannot run the aarch64 GPU venv |

- Only GH200 GPUs (gres `gpu:nvidia_gh200_120gb`). Default time limit 2 h, max 3 days. A whole node: `--exclusive` (charged as 4 GPUs).
- Compute nodes have internet access (pip and Hugging Face downloads work).
- `--cpus-per-task` and `--mem` must be given; there are no useful per-GPU defaults.

## Environment

- GPU modules: `module load GPU/buildenv-gcccuda/2026.03-cu13.0 GPU/Python/3.13.5-bare-gcc-2025b-eb`.
  `GPU/PyTorch/2.9.1-CUDA-12.9.1-eb` exists as an alternative to pip wheels *(untested)*.
- **Build the GPU venv in a GPU job** (`templates/setup-env.sbatch`): the login node is x86, the GPU nodes
  aarch64. The venv then runs only on GPU nodes; scripts that run on the login node must be stdlib-only
  (python3 3.9).
- aarch64 CUDA wheels: `--index-url https://download.pytorch.org/whl/cu128`. Known good: torch 2.11.0+cu128,
  timm 1.0.31. TensorRT on aarch64: only `tensorrt-cu12==10.13.0.35` has wheels
  (`--extra-index-url https://pypi.nvidia.com`).
- Check that a wheel exists for aarch64:
  `pip download --no-deps --platform manylinux_2_31_aarch64 --python-version 3.13 --only-binary=:all: <pkg>==<ver>`.
- x86 CPU venv for the CPU nodes: build `.venv-cpu` in a `cpu` job with
  `pip install torch==<same version> --index-url https://download.pytorch.org/whl/cpu`; for batch-1 latency
  pin threads: `OMP_NUM_THREADS=$t taskset -c 0-$((t-1))`.
- **NCCL fix** (multi-GPU on one node): the buildenv module forces an AWS-OFI NCCL plugin that torch's own
  NCCL cannot load, and DDP fails with `Failed to initialize any NET plugin`. Fix:
  `unset NCCL_NET; export NCCL_NET_PLUGIN=none` (in `HPC_JOB_ENV_EXTRA`). Multi-node DDP would need an OFI
  plugin matching torch's NCCL *(untested)*.

## Queue and budget

- The project limit `AssocGrpGRESRunMinutes` counts the **time limits** of running GPU jobs, not their
  real run time. Generous limits (e.g. 24 h) block the queue with that reason. Set limits to ~1.5x the
  measured run time; lower a waiting job with `scontrol update JobId=<id> TimeLimit=06:00:00`.
- Pending reasons: `Priority` / `Resources` = normal; `AssocGrpGRESRunMinutes` = limit above.
- Reference run times (GH200, bf16, ConvNeXt-T-size CNN): ImageNet-100 300 epochs ~3.7 h on 1 GPU;
  ImageNet-1K 300 epochs ~11 h on 4 GPUs (~10k img/s).

## Datasets

- Central datasets via modules under `/dataset/easybuild/data/...` (`module spider ImageNet`).
- ImageNet: `ImageNet-1k-data/20250917-hf-2025b` is the original ILSVRC-2012 in HF format (needs group
  `arrhpc-dataset-imagenet`). `ImageNet-1k-data/20210311-zip` is the face-blurred version (published weights
  score ~1.5 points lower on it).
- For large zip datasets keep a compact index per data-loader worker: a `zipfile.ZipFile` per worker on
  ImageNet-1K costs ~1 GB RAM each and caused an OOM kill. ~24 workers per GPU are plenty.

## Common problems

| Symptom | Cause / fix |
|---|---|
| venv python fails on the login node | the venv is aarch64: run in a GPU job, or keep login-node scripts stdlib-only |
| `Requested node configuration is not available` | `--mem` too high (max ~400G for 4 GPUs) |
| Jobs pending with `AssocGrpGRESRunMinutes` | time limits too long: lower them |
| DDP: `Failed to initialize any NET plugin` | NCCL fix above |
| pip wheel not found | no aarch64 wheel: check with the `pip download --platform` line above |
