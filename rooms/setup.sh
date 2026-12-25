#!/bin/sh
# Turns a fresh Ubuntu 24.04 machine into a PAWA room server. Run as root; safe to run again.
#   sh setup.sh rooms.example.com https://example.com [owner/repo]
# HTTPS certificates, security updates and new PAWA releases are then automatic. It holds no secrets.
# Daily play counts are kept in /var/lib/pawa/stats.json, the leaderboard in /var/lib/pawa/board.json.
# To take an entry off the leaderboard: node /opt/pawa/server.js forget <id>. The id is in /board, and in the address of its details.
set -eu
HOST=$1; ORIGINS=$2; REPO=${3:-rlsn/pawa}
export DEBIAN_FRONTEND=noninteractive
apt-get update -q; apt-get install -yq nodejs caddy curl unattended-upgrades
printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' > /etc/apt/apt.conf.d/20auto-upgrades
id pawa >/dev/null 2>&1 || useradd --system --home-dir /opt/pawa --shell /usr/sbin/nologin pawa
mkdir -p /opt/pawa

cat > /etc/systemd/system/pawa.service <<X
[Unit]
Description=PAWA room server
After=network-online.target
Wants=network-online.target
[Service]
User=pawa
Environment=PORT=8090 BIND=127.0.0.1 PAWA_ORIGINS=$ORIGINS NODE_ENV=production
ExecStart=/usr/bin/node /opt/pawa/server.js
Restart=always
RestartSec=2
MemoryMax=500M
LimitNOFILE=20000
StateDirectory=pawa
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
PrivateDevices=yes
ProtectKernelTunables=yes
ProtectControlGroups=yes
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
CapabilityBoundingSet=
[Install]
WantedBy=multi-user.target
X

cat > /usr/local/bin/pawa-update <<X
#!/bin/sh
# Installs server.js from the latest release. Waits for rooms to empty, and rolls back if the new one does not start.
set -eu
cd /opt/pawa; T=\$(mktemp -d); trap 'rm -rf "\$T"' EXIT
V=\$(curl -fsS --retry 3 -m 30 https://api.github.com/repos/$REPO/releases/latest | sed -n 's/.*"tag_name": *"\\(v[0-9.]*\\)".*/\\1/p' | head -1)
[ -n "\$V" ] || { echo "no release found"; exit 1; }
[ "\$V" = "\$(cat version 2>/dev/null || true)" ] && exit 0
curl -fsS --retry 3 -m 60 -o "\$T/server.js" "https://raw.githubusercontent.com/$REPO/\$V/server/server.js"
node --check "\$T/server.js"
if cmp -s "\$T/server.js" server.js; then echo "\$V" > version; exit 0; fi
if curl -fsS -m 5 http://127.0.0.1:8090/health 2>/dev/null | grep -q '"players":[1-9]' && [ "\${1:-}" != now ]; then echo "\$V is ready, waiting for players to finish"; exit 0; fi
[ -f server.js ] && cp server.js server.old.js
install -m 644 "\$T/server.js" server.js; systemctl restart pawa; sleep 3
if curl -fsS -m 5 http://127.0.0.1:8090/health >/dev/null; then echo "\$V" > version; echo "now running \$V"
else echo "\$V did not start, rolling back"; [ -f server.old.js ] && cp server.old.js server.js && systemctl restart pawa; exit 1; fi
X
chmod 755 /usr/local/bin/pawa-update
printf '[Unit]\nDescription=Install new PAWA releases\n[Service]\nType=oneshot\nExecStart=/usr/local/bin/pawa-update\n' > /etc/systemd/system/pawa-update.service
printf '[Unit]\nDescription=Look for new PAWA releases\n[Timer]\nOnBootSec=2min\nOnUnitActiveSec=10min\nRandomizedDelaySec=1min\n[Install]\nWantedBy=timers.target\n' > /etc/systemd/system/pawa-update.timer

printf '%s {\n\treverse_proxy 127.0.0.1:8090\n}\n' "$HOST" > /etc/caddy/Caddyfile
systemctl daemon-reload; systemctl enable pawa caddy; /usr/local/bin/pawa-update now
systemctl restart pawa; systemctl enable --now pawa-update.timer; systemctl reload-or-restart caddy
sleep 2; curl -fsS http://127.0.0.1:8090/health; echo; echo "PAWA rooms are ready for $HOST ($(cat /opt/pawa/version))"
