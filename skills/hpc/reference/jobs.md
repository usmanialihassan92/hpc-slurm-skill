# Jobs: scripts, submitting, monitoring

## Before spending allocation

`sbatch`, `scancel`, `scontrol update` and anything that starts a job spend or change the user's allocation.
Before doing one, show the user:
- the jobs (name, script, arguments), GPU type and count, time limit of each,
- the submission order (shortest first),
- the cost where the profile defines one (e.g. GPU-hours weighted by GPU type),

and wait for a go-ahead, unless the user already said to go ahead with exactly this. `sbatch --test-only`
is free and can be used any time.

## Job scripts

Make them from the templates with the user's settings, then edit the program line:
```bash
hpc render job-1gpu slurm/job-1gpu.sbatch          # 1 GPU
hpc render job-multigpu slurm/job-ddp.sbatch       # all GPUs of one node, torchrun --standalone
hpc render job-cpu slurm/job-cpu.sbatch            # CPU only
hpc render setup-env slurm/setup-env.sbatch        # venv build
```
- Submit from the project folder; command-line options override the `#SBATCH` lines:
  `hpc run 'cd $HPC_PROJ_DIR && sbatch -J name-s0 -t 06:00:00 slurm/job-1gpu.sbatch --config cfg.yaml --seed 0'`.
  Keep `#SBATCH -A` in the file.
- Logs go to `logs/<job name>-<job id>.out` (create `logs/` before the first submission).
- Make runs resumable (save `last.pt` every epoch, resume if it exists): a job that hits its time limit is
  then simply resubmitted.
- Data loaders: a moderate number of workers per GPU; very many workers multiply the memory of every
  per-worker object.
- Benchmarks: nodes are shared between jobs, so compare models **within one job**; use `--exclusive` for
  numbers that go into a paper (costs the whole node). Record `nvidia-smi` and `torch.__version__` in the log.

## Time limits and order

- Estimate each job's run time (from a smoke job) and set the limit to ~1.5x.
- Submit the shortest jobs first, so short jobs start first.
- Many sites count the *time limit* (not the real run time) of running jobs against a project limit:
  generous limits block the queue. The profile names the pending reason. Lower a waiting job's limit with
  `scontrol update JobId=<id> TimeLimit=HH:MM:SS` (limits can only be lowered).
- Some sites have a very short default time limit: always pass `-t`.

## Monitoring

```bash
hpc queue                                                  # id, name, state, elapsed, limit, nodes, reason
hpc run 'sacct -j <id> -X -o JobName%30,State,Timelimit,Elapsed,ExitCode,AllocTRES%60'
hpc run 'cd $HPC_PROJ_DIR && tail -n 50 logs/<name>-<id>.out'
hpc run 'scancel <id>'                                     # or: scancel -u $USER -n <job name>  (ask first)
hpc run 'sinfo -p <partition>'                             # node states
```
Pending reasons: `Priority` / `Resources` = normal waiting; `(None)` = being scheduled; association limits
(`AssocGrp...`) = a project limit, see the profile.

## Waiting for jobs

```bash
hpc watch <job name>          # or: hpc watch 123,124   [poll seconds, default 120]
```
Returns when no job with that name/id is left in the queue; it reconnects after a dropped connection (and
keeps trying until the user logs in again). Run it as a background command, so the session can do other
work and gets notified when it ends. Then check the result in the log (epochs reached, final line), not by
the existence of a summary file that the program may write at start.
