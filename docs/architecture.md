# Architecture

```
 Browser
    |  http :8080  (firewalld allows 8080/tcp)
    v
+------------------ RHEL host (SELinux enforcing) ------------------+
|  user: podguard  (rootless, linger enabled, systemd --user)       |
|                                                                   |
|   podguard-web (nginx) --> podguard-api (Flask) --> podguard-db   |
|          \________ podguard-net (Podman network) ________/        |
|                                                   |               |
|                                    /srv/podguard/pgdata           |
|                                    LVM (vg_podguard/lv_data)      |
|                                    XFS + fstab + container_file_t |
+-------------------------------------------------------------------+
```

| Layer | RHCSA skill | EX188 / Podman skill |
|---|---|---|
| Dedicated user, subuid/subgid | users, groups | rootless containers |
| LVM + XFS + fstab | storage | persistent volumes |
| SELinux container_file_t | semanage, restorecon | volume access |
| firewalld port 8080 | firewall | published ports |
| systemd --user + linger | systemctl, boot services | Quadlet units |
| Bash + cron alerts | scripting, cron | container health monitoring |
| Podman secret | security | secrets management |
