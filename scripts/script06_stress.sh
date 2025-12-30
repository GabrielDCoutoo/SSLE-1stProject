#!/bin/bash
# SSLE Projeto 2 - Stress Tests
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
WORK_DIR="/home/gabriel-couto/Documents/GitHub/SSLE-1stProject/ssle-projeto2"

source "$WORK_DIR/config.env"

clear
echo "========================================"
echo "  SSLE - Stress Test Menu"
echo "========================================"
echo "1) CPU Stress (Force high load on Apache)"
echo "2) Service Crash (Stop Nginx manually)"
echo "3) HTTP Flood (DDoS test on HAProxy)"
echo "0) Exit"
echo "========================================"
read -p "Select an option: " choice

case $choice in
    1)
        echo "Stressing web-apache-001..."
        incus exec web-apache-001 -- apt update && incus exec web-apache-001 -- apt install -y stress-ng
        incus exec web-apache-001 -- stress-ng --cpu 2 --timeout 60s
        ;;
    2)
        echo "Killing Nginx on web-nginx-001..."
        incus exec web-nginx-001 -- systemctl stop nginx
        echo -e "${YELLOW}Now wait 30s and check 'incus exec web-nginx-001 -- systemctl status nginx' to see it restart!${NC}"
        ;;
    3)
        # Check if HAPROXY_IP is set, if not, grab it live
        [ -z "$HAPROXY_IP" ] && HAPROXY_IP=$(incus list haproxy-lb -c 4 --format csv | cut -d' ' -f1)
        echo "Attacking HAProxy at $HAPROXY_IP..."
        ab -n 1000 -c 50 "http://$HAPROXY_IP/"
        ;;
    0) exit 0 ;;
esac