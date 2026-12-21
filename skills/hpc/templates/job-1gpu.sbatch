#!/usr/bin/env bash
# One-GPU job. Submit from the project folder, overriding name and time per run:
#   sbatch -J myrun -t 02:00:00 slurm/job-1gpu.sbatch <args for the program>
#SBATCH -A @HPC_ACCOUNT_GPU@
#SBATCH -p @HPC_PARTITION_GPU@
#SBATCH @HPC_GPU_REQUEST@
#SBATCH -t 00:30:00
#SBATCH -J job
#SBATCH -o logs/%x-%j.out
set -euo pipefail
cd "$SLURM_SUBMIT_DIR"
mkdir -p logs
@@INCLUDE env-block.sh@@
nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader || true
python -c "import torch; print('torch', torch.__version__)" || true
# TODO: replace with the project's command
python train.py "$@"
