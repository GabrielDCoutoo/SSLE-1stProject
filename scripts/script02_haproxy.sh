
set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; 
BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'

# Match the directory from the check script
WORK_DIR="../ssle-projeto2"

echo "========================================"
echo "  HAProxy Installation & Configuration"
echo "========================================"
echo ""

# 1. Load configuration
if [ ! -f "$WORK_DIR/config.env" ]; then
    echo -e "${RED}Error: config.env not found in $WORK_DIR${NC}"
    echo "Run script01_check_env.sh first!"
    exit 1
fi

source "$WORK_DIR/config.env"
echo -e "${GREEN}✓${NC} Configuration loaded from $WORK_DIR/config.env"

# 2. Create HAProxy container
CONTAINER_NAME="haproxy-lb"

if incus list -c n --format csv | grep -q "^$CONTAINER_NAME$"; then
    echo -e "${YELLOW}Container $CONTAINER_NAME already exists${NC}"
    read -p "Delete and recreate? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        incus stop "$CONTAINER_NAME" --force 2>/dev/null || true
        incus delete "$CONTAINER_NAME" 2>/dev/null || true
    else
        echo "Exiting..."
        exit 0
    fi
fi

echo -e "${CYAN}[1/5]${NC} Launching HAProxy container on $NETWORK_NAME..."
incus launch images:ubuntu/22.04 "$CONTAINER_NAME" --network "$NETWORK_NAME"

# Wait for IP
echo "Waiting for IP address..."
sleep 5
HAPROXY_IP=$(incus list "$CONTAINER_NAME" -c 4 --format csv | awk '{print $1}')

# 3. Install HAProxy
echo -e "${CYAN}[2/5]${NC} Installing HAProxy..."
incus exec "$CONTAINER_NAME" -- apt update
incus exec "$CONTAINER_NAME" -- apt install haproxy -y

# 4. Generate HAProxy Config
echo -e "${CYAN}[3/5]${NC} Configuring Load Balancer..."

# Get backend IPs from config
APACHE_1=$(grep "WEB_APACHE_001_IP" "$WORK_DIR/config.env" | cut -d'=' -f2)
APACHE_2=$(grep "WEB_APACHE_002_IP" "$WORK_DIR/config.env" | cut -d'=' -f2)
NGINX_1=$(grep "WEB_NGINX_001_IP" "$WORK_DIR/config.env" | cut -d'=' -f2)

cat > "$WORK_DIR/haproxy.cfg" <<EOF
global
    stats socket /run/haproxy/admin.sock mode 660 level admin
    stats timeout 30s

defaults
    log     global
    mode    http
    option  httplog
    timeout connect 5000
    timeout client  50000
    timeout server  50000

frontend http-in
    bind *:80
    default_backend web_servers

stats enable
    stats uri /stats
    stats refresh 10s
    stats admin if LOCALHOST

backend web_servers
    balance roundrobin
    server apache-1 $APACHE_1:80 check
    server apache-2 $APACHE_2:80 check
    server nginx-1 $NGINX_1:80 check
EOF

# Push config to container
incus file push "$WORK_DIR/haproxy.cfg" "$CONTAINER_NAME/etc/haproxy/haproxy.cfg"
incus exec "$CONTAINER_NAME" -- systemctl restart haproxy

# 5. Summary
echo ""
echo "========================================"
echo "  INSTALLATION COMPLETE!"
echo "========================================"
echo -e "${GREEN}✓${NC} HAProxy IP: $HAPROXY_IP"
echo -e "${GREEN}✓${NC} Stats: http://$HAPROXY_IP/stats"
echo ""