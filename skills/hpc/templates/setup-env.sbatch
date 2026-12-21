#!/usr/bin/env bash
# Builds the project's GPU venv (.venv) on a GPU node, so the wheels match the GPU nodes'
# CPU architecture and CUDA. Submit from the project folder: sbatch slurm/setup-env.sbatch
#SBATCH -A @HPC_ACCOUNT_GPU@
#SBATCH -p @HPC_PARTITION_GPU@
#SBATCH @HPC_GPU_REQUEST@
#SBATCH -t 01:00:00
#SBATCH -J setup-env
#SBATCH -o logs/%x-%j.out
set -euo pipefail
cd "$SLURM_SUBMIT_DIR"
WORK_ROOT="@HPC_WORK_ROOT@"
TORCH_INDEX="@HPC_TORCH_INDEX@"
export PIP_CACHE_DIR=$WORK_ROOT/.cache/pip TMPDIR=$WORK_ROOT/.cache/tmp XDG_CACHE_HOME=$WORK_ROOT/.cache
mkdir -p "$PIP_CACHE_DIR" "$TMPDIR" logs
module purge
module load @HPC_MODULES_GPU@
echo "node: $(hostname) arch: $(uname -m) python: $(python -V 2>&1)"
python -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
if [ -n "$TORCH_INDEX" ]; then pip install torch torchvision --index-url "$TORCH_INDEX"; fi
if [ -f requirements.txt ]; then pip install -r requirements.txt; fi
if [ -f pyproject.toml ] || [ -f setup.py ]; then pip install -e .; fi
pip freeze > "logs/pip-freeze-$SLURM_JOB_ID.txt"
python - <<'PY'
try:
    import torch
    print("torch", torch.__version__, "cuda:", torch.cuda.is_available(),
          torch.cuda.get_device_name(0) if torch.cuda.is_available() else "-")
except ImportError:
    print("torch not installed")
PY
curl -sI https://pypi.org >/dev/null && echo "compute-node internet: yes" || echo "compute-node internet: no"
