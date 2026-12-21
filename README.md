# hpc-slurm-skill

An agent skill that lets **Claude Code** or **OpenAI Codex** work on a **Slurm HPC cluster** for you: set
up a project and its Python environment, write job scripts, submit and watch jobs, send code, and bring
results back. You log in once; the agent reuses that login and never sees your password.

```
you › set up my project on arrhenius and run a smoke test
agent › connected: arrhenius1 as <you> (x86_64)
        sent 12 commits to /nobackup/proj/disk/<project>/<you>/my-project
        setup-env job: 1 GPU, 1 h limit, account <project>-gpu. Submit? ...
```

- **Guided setup.** On first use the agent asks for three things: which cluster, which PuTTY session or SSH
  host, and your username. It then *finds* your Slurm accounts, partitions, GPU types, CPU architecture,
  modules and candidate work folders by itself, shows you the result, and saves it after you confirm.
- **Safe by default.** It writes only inside the work folder you chose, asks before anything that spends
  allocation (`sbatch`, `scancel`), never handles passwords or 2FA, and does not retry failed logins.
- **Tested job templates.** One GPU, a full node with `torchrun`, CPU-only, and a venv build job that runs
  on the GPU nodes themselves, filled in with your settings.
- **Code sync without GitHub on the cluster.** Committed code travels as git bundles; only new commits are
  sent.
- **Cluster profiles.** Site knowledge such as GPU costs, account naming, module sets, the aarch64 GPU nodes
  of Arrhenius or the 5-minute default time limit of Kebnekaise lives in one file per cluster. Other Slurm
  clusters work without a profile; contributions of new profiles are welcome.

## How it works

Most clusters require a password and often 2FA for every new SSH connection. Instead of storing
credentials, the skill uses **connection sharing**: you log in once in a window you keep open, and every
command of the agent runs through that existing connection.

| | Windows | macOS / Linux |
|---|---|---|
| Tools | PuTTY (`plink`, `pscp`) | OpenSSH (`ssh`, `scp`) |
| Sharing | "Share SSH connections if possible" | `ControlMaster` in `~/.ssh/config` |

All cluster access goes through one script, [`skills/hpc/scripts/hpc`](skills/hpc/scripts/hpc), so both
agents (and you) use the same tested commands.

## Quick start

### 1. Connect once (Windows, PuTTY)

1. **Session:** Host Name = the cluster's login host (optionally `username@host`), Port 22, SSH.
2. **Connection → Data:** Auto-login username = your cluster username (unless you used `username@host`).
3. **Connection → SSH:** tick **Share SSH connections if possible**. This is the setting that matters:

   ![PuTTY: Connection → SSH → Share SSH connections if possible](docs/images/putty-3-share-ssh.png)

4. **Session → Saved Sessions:** give it a short name (e.g. `arrhenius`) and click **Save**.

Then: **Open**, log in with your password (and 2FA), and keep the window open while the agent works.
Tip: run `watch -n 60 'squeue --me'` in that window. It shows the agent's jobs live and keeps the
connection busy, which helps but does not guarantee that it stays up
([details](docs/putty-setup.md#keep-the-window-busy-a-live-view-of-the-agents-jobs-optional)).
Step-by-step guide with screenshots: [docs/putty-setup.md](docs/putty-setup.md).
You also need **Git Bash** (comes with [Git for Windows](https://git-scm.com/download/win)); Claude Code
on Windows already uses it.

**macOS / Linux:** add a `Host` block with `ControlMaster auto` to `~/.ssh/config` and run `ssh <host>`
once per day: [docs/openssh-setup.md](docs/openssh-setup.md).

### 2. Install

**Claude Code** (as a plugin):
```
/plugin marketplace add usmanialihassan92/hpc-slurm-skill
/plugin install hpc@hpc-slurm-skill
```
The skill is then available as `/hpc:hpc`, and Claude also uses it on its own when you mention a cluster,
`sbatch` or `squeue`.

Or as a plain personal skill (invoked as `/hpc`):
```bash
git clone https://github.com/usmanialihassan92/hpc-slurm-skill.git
cp -r hpc-slurm-skill/skills/hpc ~/.claude/skills/hpc
```

**OpenAI Codex** (skill folder in `~/.agents/skills`):
```bash
git clone https://github.com/usmanialihassan92/hpc-slurm-skill.git
mkdir -p ~/.agents/skills && cp -r hpc-slurm-skill/skills/hpc ~/.agents/skills/hpc
```
Invoke it with `$hpc` (or `/skills`), or just describe the cluster task. You can also ask Codex's built-in
`$skill-installer` to install `skills/hpc` from this repository. For one project only, put the folder in
the project's `.agents/skills/` instead.

### 3. First use

Log in to the cluster (step 1), then ask your agent, for example:

```
/hpc:hpc set up arrhenius          (Claude Code plugin; /hpc as a plain skill; $hpc in Codex)
```

It asks for the cluster, the session name and your username, scans the cluster (read-only, under a
minute), proposes accounts, modules and a work folder, and saves your answers to
`~/.config/hpc-skill/<cluster>.env` on your computer. After that, ask in plain words:

- "set up this repository as project `my-project` on arrhenius and build its venv"
- "submit the three configs, shortest first, and tell me when they finish"
- "what's running?" · "why is job 123 pending?" · "pull the results into results/"
- "port this job script to kebnekaise and benchmark it on l40s and h100"

## Supported clusters

| Cluster | Site | Profile | Status |
|---|---|---|---|
| Arrhenius | NAISS (Sweden) | [`arrhenius.md`](skills/hpc/clusters/arrhenius.md) | used daily: GH200 (aarch64) GPU nodes |
| Kebnekaise | HPC2N, Umeå (Sweden) | [`kebnekaise.md`](skills/hpc/clusters/kebnekaise.md) | used daily: V100/A100/L40s/H100 |
| any other Slurm cluster | | none needed | setup discovers the essentials; please contribute a profile |

## The `hpc` command

The agent calls it for you, but you can use it yourself from Git Bash or any POSIX shell:

```
hpc check                          # is the shared login alive?
hpc queue                          # your jobs
hpc run 'cd $HPC_PROJ_DIR && tail -n 20 logs/train-123.out'
hpc sync                           # send committed code of this repo
hpc put / hpc get [-r] ...         # copy files (relative paths = inside the project folder)
hpc watch <job name>               # wait until those jobs leave the queue
hpc render job-1gpu slurm/job.sbatch
hpc discover                       # read-only cluster scan used by setup
hpc config | hpc clusters | hpc save ...
```

Run `bash skills/hpc/scripts/hpc help` for the details.

## Your data

- Settings stay on your computer: `~/.config/hpc-skill/` (one `KEY=value` file per cluster) and an
  optional `.hpc.env` in each project. See [`config.example.env`](config.example.env).
- The script parses these files as plain text and never executes them.
- Nothing is sent anywhere except to your cluster, over your own SSH connection.

## Contributing

New cluster profiles, fixes and reports of what worked are very welcome: see
[CONTRIBUTING.md](CONTRIBUTING.md). Items marked *(untested)* in the skill have not been tried in practice
yet. If you try one, please tell us whether it worked.

## License and disclaimer

MIT, see [LICENSE](LICENSE). This is an independent project, not affiliated with or endorsed by NAISS,
HPC2N, Anthropic or OpenAI. Cluster facts are collected from practical use and may change: the official
documentation of each site is authoritative.
