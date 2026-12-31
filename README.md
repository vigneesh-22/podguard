<p align="center">
  <img src="./assets/architecture-banner.svg" alt="PodGuard Rootless 3-Tier Container Platform" width="100%" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/OS-RHEL_9_%2F_Rocky_%2F_Alma-ee0000?style=flat-square&logo=redhat&logoColor=white" alt="RHEL 9" />
  <img src="https://img.shields.io/badge/Runtime-Rootless_Podman_4.4%2B-892ca0?style=flat-square&logo=podman&logoColor=white" alt="Podman" />
  <img src="https://img.shields.io/badge/Orchestration-Quadlet_%2F_systemd_--user-0f172a?style=flat-square&logo=linux&logoColor=white" alt="Quadlet" />
  <img src="https://img.shields.io/badge/SELinux-Enforcing-16a34a?style=flat-square" alt="SELinux" />
  <img src="https://img.shields.io/badge/Exam_Track-RHCSA_%2B_EX188-b91c1c?style=flat-square" alt="RHCSA EX188" />
</p>

> **Operational Summary:** PodGuard is a hardened Red Hat Enterprise Linux server running a **3-tier web application (`Nginx → Flask API → PostgreSQL 16`)** entirely inside **rootless Podman containers**, managed declaratively as **`systemd --user` services via Quadlet**, with **SELinux enforcing**, **firewalld** exposing only `:8080/tcp`, **LVM + XFS** persistent storage, and automated **Bash + cron** health alerting.

---

## Table of Contents

1. [System Architecture](#system-architecture)
2. [Request & Health Sequence](#request--health-sequence)
3. [Quadlet Dependency Topology](#quadlet-dependency-topology)
4. [Security & Hardening Controls](#security--hardening-controls)
5. [RHCSA × EX188 Skill Mapping](#rhcsa--ex188-skill-mapping)
6. [Deployment Runbook](#deployment-runbook)
7. [API Contract](#api-contract)
8. [Repository Layout & Status](#repository-layout--status)

---

## System Architecture

```mermaid
flowchart TB
    CLIENT["🌐 Browser / curl Client"]
    FW["🛡️ firewalld<br/>Allows ONLY 8080/tcp"]

    subgraph HOST["RHEL 9 Host — SELinux: Enforcing"]
        subgraph USER["Dedicated User: podguard (rootless · linger enabled · systemd --user)"]
            subgraph NET["Isolated Bridge: podguard.network"]
                WEB["<b>podguard-web</b><br/>Nginx :80 (published 8080:80)<br/>Image: localhost/podguard-web:1.0"]
                API["<b>podguard-api</b><br/>Flask + psycopg2 :5000<br/>Image: localhost/podguard-api:1.0"]
                DB["<b>podguard-db</b><br/>PostgreSQL 16 :5432<br/>HealthCmd: pg_isready -U podguard (30s)"]
            end
            SECRET["🔑 Podman Secret<br/>podguard_db_password<br/>(injected as env target)"]
            CRON["⏱️ cron + healthcheck.sh<br/>Logs to ~/podguard-alerts.log<br/>Optional mailx alert"]
        end

        subgraph STORAGE["Persistent Storage Layer"]
            LVM["LVM: vg_podguard / lv_data"]
            XFS["Filesystem: XFS (/etc/fstab persistent mount)"]
            CTX["SELinux Context: container_file_t<br/>Mount: /srv/podguard/pgdata"]
            LVM --> XFS --> CTX
        end
    end

    CLIENT -->|"HTTP :8080"| FW --> WEB
    WEB -->|"proxy_pass http://podguard-api:5000/api/"| API
    API -->|"TCP :5432 (DB_HOST=podguard-db)"| DB
    SECRET -.->|"DB_PASSWORD"| API
    SECRET -.->|"POSTGRES_PASSWORD"| DB
    DB <-->|"Volume /var/lib/postgresql/data"| CTX
    CRON -.->|"Checks health & containers"| API
    CRON -.->|"Checks pg_isready"| DB
```

---

## Request & Health Sequence

```mermaid
sequenceDiagram
    autonumber
    participant B as Browser
    participant N as podguard-web (Nginx)
    participant A as podguard-api (Flask)
    participant P as podguard-db (Postgres 16)
    participant D as /srv/podguard/pgdata (XFS)

    B->>N: GET / (port 8080 -> 80)
    N-->>B: index.html static UI
    B->>N: POST /api/notes {"text": "hello"}
    N->>A: proxy_pass http://podguard-api:5000/api/notes
    A->>P: INSERT INTO notes (text) VALUES (...) RETURNING id
    P->>D: Persist WAL & heap blocks (container_file_t)
    P-->>A: new_id
    A-->>N: 201 Created {"id": 1, "text": "hello"}
    N-->>B: 201 Created

    Note over A,P: Health Probe (/api/health)
    A->>P: SELECT 1 (connect_timeout=3)
    alt Database reachable
        P-->>A: 1
        A-->>N: 200 OK {"status":"ok","database":"up"}
    else Database unreachable
        A-->>N: 503 Degraded {"status":"degraded","database":"down"}
    end
```

---

## Quadlet Dependency Topology

Rootless containers are declared under `quadlet/` and automatically converted to `systemd --user` units on `systemctl --user daemon-reload`:

```mermaid
graph LR
    NET["podguard.network"] --> DB["podguard-db.container<br/>Restart=always"]
    DB -->|"Requires & After"| API["podguard-api.container<br/>Restart=always"]
    API -->|"Requires & After"| WEB["podguard-web.container<br/>PublishPort=8080:80<br/>Restart=always"]
```

- Because rootless users cannot bind privileged ports (`< 1024`), `podguard-web` maps host port **8080** → container port **80**.
- `podguard-api` and `podguard-db` have **no published host ports** — they are reachable solely over `podguard.network` via internal container DNS.

---

## Security & Hardening Controls

| Control Layer | Implementation | Risk Mitigated |
| :--- | :--- | :--- |
| **Zero Root Daemon** | All containers execute under dedicated user `podguard` with `subuid`/`subgid` | Container breakout cannot directly yield host root |
| **Secrets Isolation** | Database password stored in `podguard_db_password` Podman secret | Eliminates plaintext credentials in repo or unit files |
| **SELinux Enforcing** | Dedicated volume relabeled to `container_file_t` via `semanage` + `restorecon` | Maintains MAC isolation without switching to Permissive |
| **Least-Privilege Network** | `firewalld` permits only `8080/tcp`; API & DB remain unexposed | Shrinks external attack surface to a single reverse proxy |
| **Failure Visibility** | `GET /api/health` catches DB faults cleanly (HTTP `503`), plus `healthcheck.sh` | Prevents silent database outages |

---

## RHCSA × EX188 Skill Mapping

| Platform Layer | RHCSA Objective | EX188 (DO188) Objective |
| :--- | :--- | :--- |
| User & Namespace | Users, groups, `/etc/subuid`, `/etc/subgid` | Rootless container execution |
| Storage | LVM (`vg_podguard`/`lv_data`), XFS, `/etc/fstab` | Persistent bind-mounted volumes |
| Mandatory Access Control | SELinux file contexts (`semanage fcontext`, `restorecon`) | Volume access with SELinux enforcing |
| Host Networking | `firewalld` service/port rules | Published ports & custom container networks |
| Service Lifecycle | `systemd`, boot persistence (`loginctl enable-linger`) | Quadlet units & `systemd --user` |
| Observability | Bash scripting & `cron` scheduling | Container health checks & alert logging |
| Credentials | Least-privilege configuration | Podman secrets (`type=env,target=...`) |

---

## Deployment Runbook

**Prerequisites:** RHEL 9.2+ (or Rocky / AlmaLinux 9.2+) with Podman 4.4+, `sudo`/root access, one spare block device for LVM (e.g., `/dev/sdb`), and outbound network access for pulling base images.

### Phase 1 — Host Preparation (run as `root`)

```bash
./scripts/01-create-user.sh           # Create podguard user, subuid/subgid, linger
./scripts/02-setup-storage.sh /dev/sdb 5G   # Provision LVM + XFS + fstab mount
./scripts/03-selinux-firewall.sh      # Label container_file_t & open 8080/tcp
```

### Phase 2 — Build, Deploy & Monitor (run as `podguard`)

Copy the repository to `/home/podguard/podguard`, then:

```bash
su - podguard
cd podguard
./scripts/04-deploy.sh                # Build images, create secret, deploy Quadlets
./scripts/05-install-cron.sh you@example.com   # Schedule healthcheck.sh
./scripts/verify.sh                   # End-to-end validation suite
```

Open `http://<server-ip>:8080` in your browser.

---

## API Contract

| Method | Endpoint | Success Response | Error / Behavior |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/health` | `200 {"status":"ok","database":"up"}` | `503 {"status":"degraded","database":"down","error":"..."}` |
| `GET` | `/api/notes` | `200 [{"id":1,"text":"...","created_at":"..."}]` | Auto-creates `notes` table if missing; returns latest 20 |
| `POST` | `/api/notes` | `201 {"id":1,"text":"..."}` | `400 {"error":"text is required"}` · text truncated to 500 chars |

---

## Repository Layout & Status

```text
podguard/
├── app/
│   ├── api/                 # Flask API (app.py, requirements.txt, Containerfile)
│   └── web/                 # Nginx reverse proxy (index.html, nginx.conf, Containerfile)
├── quadlet/                 # Declarative Podman Quadlet units (network + 3 containers)
├── scripts/                 # 01–05 numbered provisioning/deploy scripts + healthcheck & verify
└── docs/                    # architecture.md and TESTING.md checklist
```

> **Honest Status:** All application code, Containerfiles, Quadlet units, automation scripts, and documentation are written. See [`docs/TESTING.md`](docs/TESTING.md) to track live RHEL 9 verification results. Email alerts require `dnf install mailx` and a working MTA; alerts are always written locally to `~/podguard-alerts.log`.
