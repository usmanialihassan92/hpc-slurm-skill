# Connection

Most clusters ask for a password and often 2FA on every new SSH connection, which an agent cannot (and must
not) type. The way around it: the **user** logs in once in a window that stays open, and every command of the
agent reuses that connection without asking again.

| | Windows | macOS / Linux |
|---|---|---|
| Tool | PuTTY: `plink` (commands), `pscp` (files) | OpenSSH: `ssh`, `scp` |
| Reuse a login | Session setting "Share SSH connections if possible" + `-share` | `ControlMaster auto` + `ControlPersist` in `~/.ssh/config` |
| Never prompt | `-batch` | `-o BatchMode=yes` |
| `HPC_BACKEND` | `putty` | `openssh` |

`scripts/hpc` adds these options itself; use it instead of calling plink/ssh directly.

## PuTTY (Windows)

One-time setup (screenshots: `docs/putty-setup.md` in the repository):
1. **Session**: Host Name = the login host, Port 22, Connection type SSH.
2. **Connection → Data**: Auto-login username = the cluster username.
3. **Connection → SSH**: tick **Share SSH connections if possible**, and keep both "Permitted roles"
   (Upstream, Downstream) ticked. Without it plink/pscp ask for the password again and fail in batch mode.
   Screenshot: `docs/images/putty-share-ssh.png`.
4. **Connection**: Seconds between keepalives = `60` (fewer silent disconnects) *(untested)*.
5. **Session → Saved Sessions**: type a name (e.g. `arrhenius`), **Save**. That name is `HPC_TARGET`.

Every working session: open PuTTY, load the session, log in (password + 2FA), **keep the window open**.
The connection drops overnight or after network changes; then plink says
`FATAL ERROR: Cannot answer interactive prompts in batch mode`: ask the user to log in again. Jobs keep
running on the cluster while the connection is down; only monitoring and copying stop.

**Keeping it alive (suggest to the user, once):** instead of an idle prompt, the PuTTY window can run
`watch -n 60 'squeue --me -o "%.10i %.30j %.9T %.10M %.10l %.20R"'`. This shows the agent's jobs live, by
the names the agent gives them, and the steady output helps against idle disconnects. Do not suggest
intervals below 60 s: frequent `squeue` calls load the scheduler. It helps but is no guarantee (sleep,
network changes and session limits still drop it). Agent commands are not affected; they use their own
channels.

Run `scripts/hpc` from **Git Bash** (or another POSIX shell), not PowerShell or cmd: PowerShell mangles
quotes, `$` and pipes in remote commands. From PowerShell, call it as `bash <skill>/scripts/hpc ...`.

## OpenSSH (macOS, Linux)

`~/.ssh/config`:
```
Host arrhenius
    HostName login.hpc.arrhenius.naiss.se
    User <username>
    ControlMaster auto
    ControlPath ~/.ssh/cm-%r@%h:%p
    ControlPersist 8h
    ServerAliveInterval 60
```
Every working session: run `ssh arrhenius` in a terminal and log in; later `ssh`/`scp` calls reuse it for
8 h even after that terminal closes. `ssh -O check arrhenius` shows whether the shared connection is alive,
`ssh -O exit arrhenius` closes it.

Windows' built-in OpenSSH does not support ControlMaster; Git Bash's ssh may *(untested)*. On Windows use
PuTTY unless the cluster accepts SSH keys without 2FA (then any ssh works, with no shared login needed).

## Commands

```bash
HPC=<skill>/scripts/hpc
$HPC check                                         # login node name, user, architecture
$HPC run 'squeue -u $USER'                         # one command (single quotes: $ expands remotely)
$HPC run 'cd $HPC_PROJ_DIR && python3 - --out x.json' < scripts/export.py   # stdin goes to the command
$HPC run <<'EOF'                                   # several commands: a quoted heredoc
cd "$HPC_PROJ_DIR"
git log --oneline -1
tail -n 20 logs/latest.out
EOF
```
To pass a local value into a heredoc, use an unquoted `<<EOF` and escape the remote `$` as `\$`.
