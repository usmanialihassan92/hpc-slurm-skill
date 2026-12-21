# ---- environment block (from the hpc skill; keep in every job script) ----
WORK_ROOT="@HPC_WORK_ROOT@"
module purge
module load @HPC_MODULES_GPU@
source "$SLURM_SUBMIT_DIR/.venv/bin/activate"
export HF_HOME=$WORK_ROOT/.cache/hf XDG_CACHE_HOME=$WORK_ROOT/.cache PIP_CACHE_DIR=$WORK_ROOT/.cache/pip \
       TRITON_CACHE_DIR=$WORK_ROOT/.cache/triton TORCH_HOME=$WORK_ROOT/.cache/torch TMPDIR=$WORK_ROOT/.cache/tmp
mkdir -p "$TMPDIR"
export PYTHONUNBUFFERED=1 OMP_NUM_THREADS=${OMP_NUM_THREADS:-4}
@HPC_JOB_ENV_EXTRA@
# ---- end of environment block ----
