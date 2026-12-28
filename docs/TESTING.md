# Test checklist (tick these after you run them on your RHEL VM)

- [ ] `id podguard` exists, `loginctl show-user podguard -p Linger` shows `Linger=yes`
- [ ] `df -h /srv/podguard` shows the LVM/XFS volume; `mount | grep podguard` after reboot
- [ ] `ls -dZ /srv/podguard/pgdata` shows `container_file_t`
- [ ] `podman ps` as podguard shows 3 containers; `ps -eo user,comm | grep conmon` shows they are NOT root
- [ ] `curl localhost:8080/api/health` returns `{"database":"up","status":"ok"}`
- [ ] Add a note in the web page, restart the db service, note is still there (persistence)
- [ ] `sudo reboot` -> containers come back automatically
- [ ] `systemctl --user stop podguard-api` -> within 5 min the alert appears in `~/podguard-alerts.log`
- [ ] From another machine, port 8080 works; closing it in firewalld blocks it
