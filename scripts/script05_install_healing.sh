#!/bin/bash
# SSLE Projeto 2 - Auto-Healing Installation
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
# LOCAL WORK DIR
WORK_DIR="/home/gabriel-couto/Documents/GitHub/SSLE-1stProject/ssle-projeto2"

source "$WORK_DIR/config.env"

echo "========================================"
echo "  Auto-Healing System Installation"
echo "========================================"

# 1. Clean Prometheus IP (Remove eth0 if present)
PROM_IP=$(echo "$PROMETHEUS_IP" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+')

# 2. Setup Config Directory
sudo mkdir -p /etc/ssle-v2
sudo bash -c "cat > /etc/ssle-v2/auto-healing.conf <<EOF
PROMETHEUS_URL=http://$PROM_IP:9090
CHECK_INTERVAL=30
LOG_FILE=$WORK_DIR/logs/auto_healing.log
EOF"

# 3. Create the Systemd Service
# Running as your user (gabriel-couto) so it has access to your Incus containers
sudo bash -c "cat > /etc/systemd/system/ssle-auto-healing.service <<EOF
[Unit]
Description=SSLE Auto-Healing Controller
After=network.target

[Service]
Type=simple
User=$USER
WorkingDirectory=$WORK_DIR
ExecStart=/usr/bin/python3 $WORK_DIR/scripts/script04_controller.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF"

sudo systemctl daemon-reload
sudo systemctl enable ssle-auto-healing
sudo systemctl start ssle-auto-healing

echo -e "${GREEN}✓ Auto-healing service installed and started!${NC}"