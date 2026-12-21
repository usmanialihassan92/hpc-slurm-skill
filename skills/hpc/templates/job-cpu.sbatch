#!/usr/bin/env bash
# CPU-only job. Uses a separate venv (.venv-cpu) if the CPU nodes have another architecture
# than the GPU nodes (see the cluster profile). Submit: sbatch -J name -t 01:00:00 slurm/job-cpu.sbatch
#SBATCH -A @HPC_ACCOUNT_CPU@
#SBATCH -p @HPC_PARTITION_CPU@
#SBATCH @HPC_CPU_REQUEST@
#SBATCH -t 00:30:00
#SBATCH -J job-cpu
#SBATCH -o logs/%x-%j.out
set -euo pipefail
cd "$SLURM_SUBMIT_DIR"
mkdir -p logs
WORK_ROOT="@HPC_WORK_ROOT@"
module purge
module load @HPC_MODULES_CPU@
VENV=.venv-cpu; [ -d "$VENV" ] || VENV=.venv
source "$VENV/bin/activate"
export XDG_CACHE_HOME=$WORK_ROOT/.cache PIP_CACHE_DIR=$WORK_ROOT/.cache/pip TMPDIR=$WORK_ROOT/.cache/tmp
mkdir -p "$TMPDIR"
export PYTHONUNBUFFERED=1 OMP_NUM_THREADS=${SLURM_CPUS_PER_TASK:-1}
# TODO: replace with the project's command
python run.py "$@"
