#!/bin/bash
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

# Use your local directory path
WORK_DIR="/home/gabriel-couto/Documents/GitHub/SSLE-1stProject/ssle-projeto2"

# Load config
if [ -f "$WORK_DIR/config.env" ]; then
    source "$WORK_DIR/config.env"
fi

# Auto-detect HAProxy IP if not in config.env
if [ -z "$HAPROXY_IP" ]; then
    HAPROXY_IP=$(incus list haproxy-lb -c 4 --format csv | cut -d' ' -f1)
fi

echo "========================================"
echo "  HAProxy Failover Test"
echo "========================================"
echo "Testing HAProxy at: $HAPROXY_IP"

# Step 1: Baseline
echo -e "\nStep 1: Checking Baseline..."
for IP in $WEB_APACHE_001_IP $WEB_APACHE_002_IP $WEB_NGINX_001_IP; do
    if curl -s -o /dev/null --head --fail "http://$IP"; then
        echo -e "  ${GREEN}✓${NC} $IP is UP"
    fi
done

# Step 2: Failover
echo -e "\nStep 2: Stopping web-apache-001..."
incus stop web-apache-001
echo "Waiting 10s for health check..."
sleep 10

# Step 3: Verify Availability
echo -e "\nStep 3: Verifying HAProxy Availability via $HAPROXY_IP..."
SUCCESS=0
for i in {1..5}; do
    if curl -s -o /dev/null --head --fail "http://$HAPROXY_IP/"; then
        echo -e "  Request $i: ${GREEN}Success${NC}"
        ((SUCCESS++))
    else
        echo -e "  Request $i: ${RED}Failed${NC}"
    fi
    sleep 1
done

# Step 4: Recovery
echo -e "\nStep 4: Restarting web-apache-001..."
incus start web-apache-001

if [ $SUCCESS -eq 5 ]; then
    echo -e "\n${GREEN}✓ PASS: HAProxy redirected traffic successfully!${NC}"
else
    echo -e "\n${RED}✗ FAIL: Service unavailable during failover.${NC}"
fi