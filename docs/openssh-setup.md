# OpenSSH setup (macOS, Linux)

*(untested by the authors so far: please report whether it works for you.)*

The same idea as PuTTY's connection sharing: you log in once, and later `ssh`/`scp` calls reuse that
connection without asking for a password or 2FA. OpenSSH calls this **ControlMaster**.

## One-time setup

Add a block per cluster to `~/.ssh/config` (create the file if needed, `chmod 600 ~/.ssh/config`):

```
Host arrhenius
    HostName login.hpc.arrhenius.naiss.se
    User <your username>
    ControlMaster auto
    ControlPath ~/.ssh/cm-%r@%h:%p
    ControlPersist 8h
    ServerAliveInterval 60

Host kebnekaise
    HostName kebnekaise.hpc2n.umu.se
    User <your username>
    ControlMaster auto
    ControlPath ~/.ssh/cm-%r@%h:%p
    ControlPersist 8h
    ServerAliveInterval 60
```

The `Host` name (`arrhenius`) is what setup asks for, with backend `openssh`.

## Every working session

```bash
ssh arrhenius            # log in (password, 2FA); you may close this terminal afterwards
ssh -O check arrhenius   # "Master running" = the agent can work
ssh -O exit arrhenius    # close the shared connection when done
```
With `ControlPersist 8h` the shared connection stays for 8 hours after the last use, even after the
terminal is closed.

## Notes

- `ControlPersist` keeps the shared connection after the terminal is closed. If you keep the terminal open
  anyway, `watch -n 60 'squeue --me'` in it gives a live view of the agent's jobs. See
  [putty-setup.md](putty-setup.md#keep-the-window-busy-a-live-view-of-the-agents-jobs-optional).

- The skill calls `ssh -o BatchMode=yes`, so it fails instead of prompting when no shared connection is
  alive; it then asks you to log in again.
- If your site accepts SSH keys without 2FA, a key alone also works (no ControlMaster needed).
- **Windows:** the built-in Windows OpenSSH does not support ControlMaster. Use PuTTY
  ([putty-setup.md](putty-setup.md)), or OpenSSH from Git Bash/WSL *(untested)*.
