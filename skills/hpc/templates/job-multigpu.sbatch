#!/usr/bin/env bash
# Several GPUs on ONE node with torchrun (DDP). Submit from the project folder:
#   sbatch -J myrun -t 06:00:00 slurm/job-multigpu.sbatch <args for the program>
#SBATCH -A @HPC_ACCOUNT_GPU@
#SBATCH -p @HPC_PARTITION_GPU@
#SBATCH --nodes=1
#SBATCH @HPC_GPU_REQUEST_MULTI@
#SBATCH -t 00:30:00
#SBATCH -J job-ddp
#SBATCH -o logs/%x-%j.out
set -euo pipefail
cd "$SLURM_SUBMIT_DIR"
mkdir -p logs
@@INCLUDE env-block.sh@@
NGPU=$(nvidia-smi -L | wc -l)
echo "GPUs on node: $NGPU"
# TODO: replace train.py with the project's entry point
torchrun --standalone --nproc_per_node="$NGPU" train.py "$@"
