# <Cluster name> (<site>): cluster profile

Copy this file to `clusters/<name>.md` and fill it in. Write only facts that hold for **every** user of the
cluster: no usernames, project ids or personal folders (those go in the user's settings file). Mark what you
have not tried yourself as *(untested)*. Link the official documentation.

## Setup defaults

Suggested values for `hpc save <name> ...`. Leave `<...>` where each user has their own value.

```
HPC_PROFILE=<name>
HPC_HOST=<login host>
HPC_BACKEND=putty                      # or openssh
HPC_TARGET=<name>
HPC_USER=<username>
HPC_WORK_ROOT=<pattern of a project/storage folder, e.g. /proj/<project>/<user>>
HPC_ACCOUNT_GPU=<pattern of the Slurm account for GPU jobs>
HPC_ACCOUNT_CPU=<... for CPU jobs; may be the same>
HPC_PARTITION_GPU=<partition, or empty if Slurm routes jobs itself>
HPC_PARTITION_CPU=
HPC_GPU_REQUEST=<options for one GPU, e.g. --gpus=1 --cpus-per-task=16 --mem=64G>
HPC_GPU_REQUEST_MULTI=<options for all GPUs of one node>
HPC_CPU_REQUEST=<options for a CPU job>
HPC_MODULES_GPU=<modules to load for GPU jobs, full versions>
HPC_MODULES_CPU=
HPC_TORCH_INDEX=<PyTorch wheel index for the GPU nodes' CUDA and architecture>
HPC_JOB_ENV_EXTRA=<extra shell lines for every job, separated by ;  - or empty>
```

## Connection
Login hosts; whether SSH keys are accepted; 2FA.

## Accounts and storage
How accounts are named and passed to `-A`; where project storage lives; home size; quota commands.

## Hardware
Node types, CPU architecture of login vs compute nodes (matters for venvs), GPU types and how to request
them, defaults per GPU, maximum walltime, default walltime, internet on compute nodes.

## Environment
Module system and a known-good module set; where to build the venv; site quirks (e.g. NCCL settings).

## Queue and budget
How usage is charged (per GPU type? time limit or real time?), pending reasons that mean "limit reached",
free dry-run commands.

## Datasets
Central datasets and how to access them.

## Common problems
| Symptom | Cause / fix |
|---|---|
