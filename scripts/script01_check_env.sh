#!/bin/bash
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
# Improved Path Logic
WORK_DIR="$(pwd)/ssle-projeto2"

echo "========================================"
echo "  SSLE Projeto 2 - Environment Check"
echo "========================================"
echo "Working Directory: $WORK_DIR"

# 1. Network Check
if incus network list | grep -qE "ssle-net|ssle-net-v2"; then
    NETWORK_NAME=$(incus network list | grep -oE "ssle-net(-v2)?" | head -1)
    echo -e "${GREEN}✓${NC} Network $NETWORK_NAME exists"
else
    echo -e "${RED}✗${NC} No network found"; exit 1
fi

# 2. Container Check (Improved detection)
echo "3. Checking containers..."
APACHE_COUNT=$(incus list -c n --format csv | grep -c "apache" || true)
NGINX_COUNT=$(incus list -c n --format csv | grep -c "nginx" || true)

incus list -c n --format csv | while read -r name; do
    echo -e "   ${GREEN}✓${NC} Found: $name"
done

if [ $APACHE_COUNT -lt 1 ] || [ $NGINX_COUNT -lt 1 ]; then
    echo -e "${YELLOW}⚠${NC} Missing backends (Apache: $APACHE_COUNT, Nginx: $NGINX_COUNT)"
    exit 1
fi

# 3. Save config.env
mkdir -p "$WORK_DIR"
cat > "$WORK_DIR/config.env" <<EOF
NETWORK_NAME=$NETWORK_NAME
WORK_DIR=$WORK_DIR
EOF

# Map IPs to the config
incus list -c n,4 --format csv | tr -d ' ' | while IFS=, read -r name ip; do
    VAR=$(echo "$name" | tr '[:lower:]' '[:upper:]' | tr '-' '_')
    echo "${VAR}_IP=$ip" >> "$WORK_DIR/config.env"
done

echo -e "${GREEN}✓ Environment is ready!${NC}"