# PodGuard – Secure Rootless Container Platform on RHEL

A hardened Red Hat Enterprise Linux server that runs a 3-tier app (**Nginx → Flask API → PostgreSQL**) using **rootless Podman**, managed as **systemd services (Quadlet)**, with **SELinux enforcing**, **firewalld**, **LVM + XFS** persistent storage, and **Bash + cron** health alerts.

Built to practise the skills from **RHCSA** and **EX188 (DO188) – Containers with Podman**.

## What it demonstrates
| RHCSA | EX188 / Podman |
|---|---|
| Users, groups, subuid/subgid | Rootless containers |
| LVM, XFS, persistent mounts (fstab) | Persistent container volumes |
| SELinux contexts (semanage, restorecon) | Volume access under SELinux |
| firewalld | Published ports |
| systemd, boot services | Quadlet units, `systemd --user` |
| Bash scripting, cron | Container health monitoring |

## Structure
```
app/api       Flask API + Containerfile
app/web       Nginx front end + Containerfile
quadlet/      Podman Quadlet units (network + 3 containers)
scripts/      Setup, deploy, health check and verify scripts
docs/         Architecture and test checklist
```

## Requirements
RHEL 9 (or Rocky/Alma 9) VM, root/sudo access, one spare disk for LVM (e.g. `/dev/sdb`), internet access to pull images.

## Setup (in order)
```bash
# as root
./scripts/01-create-user.sh
./scripts/02-setup-storage.sh /dev/sdb 5G
./scripts/03-selinux-firewall.sh

# copy the project to /home/podguard/podguard, then as the podguard user
su - podguard
cd podguard
./scripts/04-deploy.sh
./scripts/05-install-cron.sh you@example.com
./scripts/verify.sh
```
Open `http://<server-ip>:8080`.

## Security choices
- Containers run **rootless** under a dedicated user, no root daemon.
- DB password stored as a **Podman secret**, not in the repo.
- Only port **8080** is opened in firewalld; SELinux stays **enforcing**.
- Data lives on a separate LVM/XFS volume labelled `container_file_t`.

## Project status
Honest status – update this as you test (see `docs/TESTING.md`):
- Written: all code, Quadlet units, scripts, docs
- Tested on RHEL: *(fill in after you run it)*

## Notes
- Email alerts need a mail command (`dnf install mailx`) and a working MTA; alerts are always also written to `~/podguard-alerts.log`.
- Quadlet needs Podman 4.4+ (RHEL 9.2+).
