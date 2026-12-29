# Linux admin lab

Bash scripts for the jobs that come up on almost every Ubuntu server: locking down SSH, adding users, checking health, taking backups and cleaning up logs. I wrote them for an Ubuntu 24.04 VM and they're meant to be read as much as run, so each one has comments on why it does what it does.

## Scripts

| Script | What it does |
|---|---|
| `scripts/harden-ssh.sh` | Turns off password and root login so only SSH keys work. It checks the admin user has a key first and runs `sshd -t` before reloading, so a typo can't lock me out. |
| `scripts/add-user.sh` | Creates a user with a locked password, installs their public key with the right permissions (700 on `.ssh`, 600 on `authorized_keys`) and can add them to `sudo`. |
| `scripts/health-check.sh` | Load, memory, disk and failed systemd services against limits. Exits 1 when something is wrong, so cron or monitoring can react. |
| `scripts/backup.sh` | Dated `tar.gz` of any folders, checks the archive can be read back, deletes backups older than `KEEP_DAYS`. |
| `scripts/log-cleanup.sh` | Removes old rotated logs and shrinks the systemd journal. `DRY_RUN=1` shows what would go first. |
| `cron/crontab.example` | Health check every 15 minutes, backup at 01:30, log cleanup on Sundays. |

## Try it

```bash
git clone https://github.com/ammtee/linux-admin-lab.git
cd linux-admin-lab
bash scripts/health-check.sh
BACKUP_DIR=~/backups bash scripts/backup.sh ~/Documents
sudo DRY_RUN=1 bash scripts/log-cleanup.sh
```

Health check output from the EC2 test run:

```
Health check on ip-172-31-19-137 at 2026-12-29 17:47:34
OK    load average 0.65
OK    memory 39% used
OK    disk / at 44%
OK    disk /boot at 14%
OK    no failed services
```

## SSH hardening, the safe way

1. From my laptop: `ssh-keygen -t ed25519` then `ssh-copy-id me@server`
2. Log in with the key and keep that session open
3. `sudo bash scripts/harden-ssh.sh me`
4. In a second terminal: `ssh me@server` should work, and `ssh -o PubkeyAuthentication=no me@server` should fail with `Permission denied (publickey)`

The settings go in `/etc/ssh/sshd_config.d/50-hardening.conf` instead of editing the main file, so an Ubuntu update can't overwrite them and they're easy to undo.

## Checks

All scripts pass [ShellCheck](https://www.shellcheck.net/). The health check and backup scripts can run without root; the others need `sudo` because they change system files.

## Status

- [x] Scripts written and checked with ShellCheck
- [x] Run end to end on a fresh Ubuntu 24.04 EC2 instance on 29 Dec 2026, including the SSH hardening (password login refused, key login works). Output in [docs/test-run.txt](docs/test-run.txt)
