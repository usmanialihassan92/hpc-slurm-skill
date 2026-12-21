# hpc-slurm-skill

**Let Claude Code or Codex drive your Slurm cluster.** It sets up projects, submits and watches jobs,
syncs code, and pulls results back, all through *your* logged-in SSH session. No passwords are shared.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Claude Code plugin](https://img.shields.io/badge/Claude_Code-plugin-d97757)
![Codex skill](https://img.shields.io/badge/Codex-skill-black)
![Slurm](https://img.shields.io/badge/Slurm-any_cluster-2f6db5)

```text
you   › set up this repo on arrhenius and run a smoke test
agent › ✔ connected to arrhenius as <you>
        ✔ sent 12 commits to <work folder>/my-project
        ? submit setup-env (1 GPU, 1 h, account <project>-gpu)?
```

## Features

| Feature | What it does |
|---|---|
| 🧭 **Guided setup** | You enter 3 things; it finds your accounts, partitions, GPUs, modules and work folder itself |
| 🚀 **Jobs** | Ready-made job templates, shortest-first submission, cost shown before it spends allocation |
| 👀 **Monitoring** | Queue status, pending reasons, waits for jobs to finish |
| 🔄 **Code and results** | Code sync with git bundles (no GitHub needed on the cluster), safe file transfer |
| 🔒 **Safe** | Writes only to your work folder, never handles passwords or 2FA |

## Quick start

### 1 · Log in once with PuTTY (Windows)

<table>
<tr>
<td align="center" width="33%"><img src="docs/images/putty-1-session.png" alt="PuTTY Session page"><br><b>Session</b><br>host · port 22 · SSH · name it · <b>Save</b></td>
<td align="center" width="33%"><img src="docs/images/putty-2-data.png" alt="PuTTY Connection > Data"><br><b>Connection → Data</b><br>your username<br>(or use <code>user@host</code>)</td>
<td align="center" width="33%"><img src="docs/images/putty-3-share-ssh.png" alt="PuTTY Connection > SSH"><br><b>Connection → SSH</b><br>☑ <b>Share SSH connections</b><br>(the key setting)</td>
</tr>
</table>

Open the session, log in, and **keep the window open**. The agent's commands use this connection.<br>
💡 Run `watch -n 60 'squeue --me'` in that window to follow the agent's jobs live:

<img src="docs/images/putty-4-watch-squeue.png" alt="PuTTY window showing watch squeue with running and pending jobs" width="720">

Full guide: [PuTTY](docs/putty-setup.md) · [macOS / Linux (OpenSSH)](docs/openssh-setup.md)

### 2 · Install

**Claude Code**

```text
/plugin marketplace add usmanialihassan92/hpc-slurm-skill
/plugin install hpc@hpc-slurm-skill
```

**Codex**

```bash
git clone https://github.com/usmanialihassan92/hpc-slurm-skill.git
mkdir -p ~/.agents/skills && cp -r hpc-slurm-skill/skills/hpc ~/.agents/skills/hpc
```

### 3 · Go

```text
/hpc:hpc set up arrhenius        # Codex: $hpc set up arrhenius
```

After setup, just ask in plain words:

> *"what's running?"* · *"submit these three configs, shortest first"* · *"why is job 123 pending?"* ·
> *"pull the results into results/"* · *"benchmark this on l40s and h100 on kebnekaise"*

## Supported clusters

| Cluster | Site | GPUs |
|---|---|---|
| [Arrhenius](skills/hpc/clusters/arrhenius.md) | NAISS, Sweden | GH200 (aarch64) |
| [Kebnekaise](skills/hpc/clusters/kebnekaise.md) | HPC2N, Sweden | V100 · A100 · L40s · H100 |
| *any Slurm cluster* | | auto-discovered: [add a profile](CONTRIBUTING.md) |

<details>
<summary><b>How it works</b></summary>

<br>

Clusters ask for a password (often 2FA) on every new connection. Instead of storing credentials, the skill
reuses the session you opened. PuTTY does this with **Share SSH connections**, OpenSSH with
**ControlMaster**.

Every cluster command goes through one script, [`skills/hpc/scripts/hpc`](skills/hpc/scripts/hpc):

```text
hpc check | queue | watch <job> | sync | run '<cmd>' | put/get | render <template> | discover
```

Your settings stay on your computer in `~/.config/hpc-skill/<cluster>.env` (example:
[config.example.env](config.example.env)). The script reads them as plain text and never runs them.
</details>

<details>
<summary><b>Other install options</b></summary>

<br>

- **Claude Code, as a plain skill** (invoked as `/hpc`): copy `skills/hpc` to `~/.claude/skills/hpc`.
- **Codex, for one project only**: copy `skills/hpc` into that project's `.agents/skills/`.
- **Windows**: needs [Git for Windows](https://git-scm.com/download/win), which provides Git Bash.
</details>

## Contributing · License

New cluster profiles and "this worked for me" reports are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md).
MIT licensed. An independent project, not affiliated with NAISS, HPC2N, Anthropic or OpenAI. Each site's
official documentation is authoritative.
