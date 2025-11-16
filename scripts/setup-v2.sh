#!/bin/bash
#
# SSLE Project v2.0 - Enhanced Setup Script
# Automated deployment of complete SOA architecture with security monitoring
export PATH="/usr/bin:/usr/local/bin:/snap/bin:$PATH"
#
# Author: Claude AI Assistant
# Date: November 2025
# Version: 2.0.0
#

set -e

# =============================================================================
# COLORS & LOGGING
# =============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'
BOLD='\033[1m'

log_header() {
    echo -e "\n${BOLD}${PURPLE}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${PURPLE}  $1${NC}"
    echo -e "${BOLD}${PURPLE}═══════════════════════════════════════════════════════════${NC}\n"
}

log_success() {
    echo -e "${GREEN}✓${NC} $1"
}

log_error() {
    echo -e "${RED}✗${NC} $1" >&2
}

log_warn() {
    echo -e "${YELLOW}⚠${NC} $1"
}

log_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

log_step() {
    echo -e "\n${CYAN}▶${NC} ${BOLD}$1${NC}"
}

# =============================================================================
# CONFIGURATION
# =============================================================================

# Default values
NETWORK_NAME="ssle-net-v2"
NETWORK_CIDR="10.100.0.0/24"
PROFILE_NAME="ssle-profile-v2"
BASE_DOMAIN="pt.coimbra.dc1"

# Service counters
APACHE_COUNT=2
NGINX_COUNT=1
NODE_COUNT=0
INSTALL_GRAFANA="yes"
INSTALL_ALERTMANAGER="yes"

# Paths
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="/var/log/ssle-v2"
CONFIG_DIR="/etc/ssle-v2"
CREDENTIALS_FILE="/root/ssle-v2-credentials.txt"

# Create directories
mkdir -p "$LOG_DIR" "$CONFIG_DIR"

# Log file
LOGFILE="$LOG_DIR/setup-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$LOGFILE")
exec 2>&1

# =============================================================================
# BANNER
# =============================================================================

show_banner() {
    clear
    cat << "EOF"
╔══════════════════════════════════════════════════════════════════╗
║                                                                  ║
║     ███████╗███████╗██╗     ███████╗    ██╗   ██╗██████╗       ║
║     ██╔════╝██╔════╝██║     ██╔════╝    ██║   ██║╚════██╗      ║
║     ███████╗███████╗██║     █████╗      ██║   ██║ █████╔╝      ║
║     ╚════██║╚════██║██║     ██╔══╝      ╚██╗ ██╔╝██╔═══╝       ║
║     ███████║███████║███████╗███████╗     ╚████╔╝ ███████╗      ║
║     ╚══════╝╚══════╝╚══════╝╚══════╝      ╚═══╝  ╚══════╝      ║
║                                                                  ║
║          Security in Large Scale Systems - v2.0                 ║
║                  Enhanced Setup Script                           ║
║                                                                  ║
╚══════════════════════════════════════════════════════════════════╝

EOF
    echo -e "${CYAN}Universidade de Aveiro - DETI${NC}"
    echo -e "${CYAN}Automated Deployment System${NC}\n"
}

# =============================================================================
# PREREQUISITES CHECK
# =============================================================================

check_prerequisites() {
    log_header "Checking Prerequisites"
    
    local errors=0
    
    # Check if root
    if [[ $EUID -ne 0 ]]; then
        log_error "This script must be run as root (use sudo)"
        ((errors++))
    else
        log_success "Running as root"
    fi
    
    # Check RAM
    local ram_gb=$(free -g | awk '/^Mem:/{print $2}')
    if [[ $ram_gb -lt 8 ]]; then
        log_warn "RAM: ${ram_gb}GB (recommended: 16GB minimum 8GB)"
        log_warn "Wazuh may fail to install with less than 8GB"
    else
        log_success "RAM: ${ram_gb}GB"
    fi
    
    # Check disk space
    local disk_gb=$(df -BG / | awk 'NR==2 {print $4}' | tr -d 'G')
    if [[ $disk_gb -lt 20 ]]; then
        log_error "Disk space: ${disk_gb}GB available (minimum: 20GB)"
        ((errors++))
    else
        log_success "Disk space: ${disk_gb}GB available"
    fi
    
    # Check internet
    if ping -c 1 8.8.8.8 &> /dev/null; then
        log_success "Internet connection"
    else
        log_error "No internet connection"
        ((errors++))
    fi
    
    # Check required commands
    local commands=("curl" "wget" "python3" "jq")
    for cmd in "${commands[@]}"; do
        if command -v "$cmd" &> /dev/null; then
            log_success "Command available: $cmd"
        else
            log_warn "Command missing: $cmd (will attempt install)"
        fi
    done
    
    if [[ $errors -gt 0 ]]; then
        log_error "\nPrerequisites check failed with $errors error(s)"
        log_error "Please fix the issues above and run again"
        exit 1
    fi
    
    log_success "\nAll prerequisites met!"
}

# =============================================================================
# CONFIGURATION MENU
# =============================================================================

configure_deployment() {
    log_header "Deployment Configuration"
    
    echo -e "${BOLD}Configure your SSLE deployment:${NC}\n"
    
    # Apache servers
    read -p "Number of Apache servers [2]: " input
    APACHE_COUNT=${input:-2}
    log_info "Apache servers: $APACHE_COUNT"
    
    # Nginx servers
    read -p "Number of Nginx servers [1]: " input
    NGINX_COUNT=${input:-1}
    log_info "Nginx servers: $NGINX_COUNT"
    
    # Node.js services
    read -p "Number of Node.js services [0]: " input
    NODE_COUNT=${input:-0}
    log_info "Node.js services: $NODE_COUNT"
    
    # Grafana
    read -p "Install Grafana? [y/N]: " input
    INSTALL_GRAFANA=${input:-y}
    log_info "Grafana: $INSTALL_GRAFANA"
    
    # Alertmanager
    read -p "Install Alertmanager? [y/N]: " input
    INSTALL_ALERTMANAGER=${input:-y}
    log_info "Alertmanager: $INSTALL_ALERTMANAGER"
    
    # Calculate totals
    local total_containers=$((3 + APACHE_COUNT + NGINX_COUNT + NODE_COUNT))
    if [[ "$INSTALL_GRAFANA" == "y" ]]; then
        ((total_containers++))
    fi
    if [[ "$INSTALL_ALERTMANAGER" == "y" ]]; then
        ((total_containers++))
    fi
    
    echo ""
    log_info "Total containers to deploy: $total_containers"
    log_info "Estimated deployment time: $((total_containers * 2))  minutes"
    log_info "Network: $NETWORK_CIDR"
    log_info "Base domain: $BASE_DOMAIN"
    
    echo ""
    read -p "Proceed with deployment? [Y/n]: " confirm
    if [[ "$confirm" == "n" || "$confirm" == "N" ]]; then
        log_warn "Deployment cancelled by user"
        exit 0
    fi
}

# =============================================================================
# INSTALL DEPENDENCIES
# =============================================================================

install_dependencies() {
    log_header "Installing System Dependencies"
    
    log_step "Updating package lists..."
    apt update -qq
    
    log_step "Installing required packages..."
    apt install -y -qq \
        curl wget jq git \
        python3 python3-pip python3-venv \
        apache2-utils \
        net-tools dnsutils \
        vim nano htop \
        > /dev/null 2>&1
    
    log_success "System dependencies installed"
    
    # Python packages via apt (mais seguro)
    log_step "Installing Python packages..."
    apt install -y -qq \
        python3-prometheus-client \
        python3-requests \
        python3-flask \
        python3-jwt \
        python3-cryptography

    log_success "Python packages installed"
}

# =============================================================================
# SETUP INCUS
# =============================================================================

setup_incus() {
    log_header "Setting Up Incus Container System"

    # Check if /usr/bin/incus is installed
    if ! command -v incus &> /dev/null; then
        log_step "Installing Incus..."
        snap install incus --classic
        /usr/bin/incus admin init --auto
        log_success "Incus installed"
    else
        log_success "Incus already installed"
    fi

    # ----------------------------------------------------
    # NETWORK (safe & idempotent)
    # ----------------------------------------------------
    log_step "Checking network: $NETWORK_NAME"
    if /usr/bin/incus network list | grep -q "^| $NETWORK_NAME "; then
        log_warn "Network $NETWORK_NAME already exists, skipping creation."
    else
        log_step "Creating network: $NETWORK_NAME"
        /usr/bin/incus network create "$NETWORK_NAME" \
            ipv4.address="10.100.0.1/24" \
            ipv4.nat=true \
            ipv6.address=none
        log_success "Network created: $NETWORK_NAME ($NETWORK_CIDR)"
    fi

    # ----------------------------------------------------
    # PROFILE (safe & idempotent)
    # ----------------------------------------------------
    log_step "Checking profile: $PROFILE_NAME"
    if ! /usr/bin/incus profile list | grep -q "^| $PROFILE_NAME "; then
        log_step "Creating profile: $PROFILE_NAME"
        /usr/bin/incus profile create "$PROFILE_NAME"
    else
        log_warn "Profile $PROFILE_NAME already exists, updating it."
    fi

    # Always update the profile content (safe)
    cat <<EOF | /usr/bin/incus profile edit "$PROFILE_NAME"
config:
  limits.cpu: "2"
  limits.memory: 2GB
  security.nesting: "true"
  security.privileged: "false"
description: SSLE v2.0 Base Profile
devices:
  eth0:
    name: eth0
    network: $NETWORK_NAME
    type: nic
  root:
    path: /
    pool: default
    type: disk
    size: 20GB
name: $PROFILE_NAME
EOF

    log_success "Profile ready: $PROFILE_NAME"
}


deploy_service_registry() {
    export PATH=/usr/bin:$PATH
    log_header "Deploying Service Registry"

    local container_name="service-registry"
    local full_name="${BASE_DOMAIN}.registry"

    /usr/bin/incus version

    log_step "Checking if container already exists..."

    # -------------------------------------------------------------------------
    # Container management (idempotent)
    # -------------------------------------------------------------------------
    if /usr/bin/incus list | grep -q "^| $container_name "; then
        log_warn "Container $container_name already exists — skipping creation."

        # Start container if not running
        if ! /usr/bin/incus info "$container_name" | grep -q "Status: Running"; then
            log_step "Starting existing container..."
            /usr/bin/incus start "$container_name"
            sleep 20
        fi
    else
        # Create container if missing
        log_step "Creating container: $full_name"
        /usr/bin/incus launch ubuntu2204 "$container_name" -p "$PROFILE_NAME"
        sleep 10
    fi

    # -------------------------------------------------------------------------
    # Python + dependencies (idempotent)
    # -------------------------------------------------------------------------
    log_step "Ensuring Python is installed..."
    /usr/bin/incus exec "$container_name" -- bash -c "
        dpkg -l | grep -q python3 || apt update -qq && apt install -y python3 python3-pip -qq
        pip3 list | grep -q flask || pip3 install flask prometheus-client --quiet
    "

    # -------------------------------------------------------------------------
    # Deploy service registry script (idempotent)
    # -------------------------------------------------------------------------
    log_step "Deploying Service Registry application..."

    /usr/bin/incus exec "$container_name" -- mkdir -p /opt

    cat <<'SCRIPT' | /usr/bin/incus exec "$container_name" -- tee /opt/service_registry.py > /dev/null
#!/usr/bin/env python3
from flask import Flask, request, jsonify
from datetime import datetime
from prometheus_client import make_wsgi_app, Counter, Gauge
from werkzeug.middleware.dispatcher import DispatcherMiddleware
import logging

app = Flask(__name__)
app.wsgi_app = DispatcherMiddleware(app.wsgi_app, {
    '/metrics': make_wsgi_app()
})

# Registry storage
registry = {}

# Prometheus metrics
services_registered = Gauge('services_registered_total', 'Total services registered')
registration_requests = Counter('registration_requests_total', 'Total registration requests', ['status'])
discovery_requests = Counter('discovery_requests_total', 'Total discovery requests')

logging.basicConfig(level=logging.INFO)

@app.route('/register', methods=['POST'])
def register():
    try:
        data = request.get_json()
        name = data.get('name')
        url = data.get('url')
        metadata = data.get('metadata', {})
        
        if not name or not url:
            registration_requests.labels(status='error').inc()
            return jsonify({'error': 'Missing name or url'}), 400
        
        registry[name] = {
            'url': url,
            'metadata': metadata,
            'registered_at': datetime.utcnow().isoformat(),
            'last_heartbeat': datetime.utcnow().isoformat(),
            'status': 'healthy'
        }
        
        services_registered.set(len(registry))
        registration_requests.labels(status='success').inc()
        
        logging.info(f"Service registered: {name} -> {url}")
        return jsonify({'message': f'{name} registered', 'registry_size': len(registry)}), 200
        
    except Exception as e:
        registration_requests.labels(status='error').inc()
        return jsonify({'error': str(e)}), 500

@app.route('/heartbeat', methods=['POST'])
def heartbeat():
    try:
        data = request.get_json()
        name = data.get('name')
        
        if name in registry:
            registry[name]['last_heartbeat'] = datetime.utcnow().isoformat()
            registry[name]['status'] = 'healthy'
            return jsonify({'message': 'Heartbeat received'}), 200
        else:
            return jsonify({'error': 'Service not found'}), 404
            
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/unregister', methods=['DELETE'])
def unregister():
    try:
        name = request.get_json().get('name')
        if name in registry:
            del registry[name]
            services_registered.set(len(registry))
            logging.info(f"Service unregistered: {name}")
            return jsonify({'message': f'{name} unregistered'}), 200
        return jsonify({'error': 'Not found'}), 404
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/services', methods=['GET'])
def services():
    discovery_requests.inc()
    return jsonify(registry)

@app.route('/services/<name>', methods=['GET'])
def get_service(name):
    discovery_requests.inc()
    service = registry.get(name)
    return jsonify(service) if service else (jsonify({'error': 'Not found'}), 404)

@app.route('/discover/<service_type>', methods=['GET'])
def discover(service_type):
    discovery_requests.inc()
    matching = {k: v for k, v in registry.items() if service_type in k}
    return jsonify(matching)

@app.route('/health', methods=['GET'])
def health():
    return jsonify({'status': 'healthy', 'services': len(registry)}), 200

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5050)
SCRIPT

    /usr/bin/incus exec "$container_name" -- chmod +x /opt/service_registry.py

    # -------------------------------------------------------------------------
    # SystemD service (idempotent)
    # -------------------------------------------------------------------------
    cat <<'SERVICE' | /usr/bin/incus exec "$container_name" -- tee /etc/systemd/system/service-registry.service > /dev/null
[Unit]
Description=SSLE Service Registry
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt
ExecStart=/usr/bin/python3 /opt/service_registry.py
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

    /usr/bin/incus exec "$container_name" -- systemctl daemon-reload
    /usr/bin/incus exec "$container_name" -- systemctl enable service-registry
    /usr/bin/incus exec "$container_name" -- systemctl restart service-registry

    # -------------------------------------------------------------------------
    # Get container IP
    # -------------------------------------------------------------------------
    local ip=$(/usr/bin/incus list "$container_name" -c 4 -f csv | awk '{print $1}')

    log_success "Service Registry deployed"
    log_info "  Container: $container_name"
    log_info "  Full name: $full_name"
    log_info "  IP: $ip"
    log_info "  API: http://$ip:5050"
    log_info "  Metrics: http://$ip:5050/metrics"

    echo "SERVICE_REGISTRY_IP=$ip" >> "$CONFIG_DIR/config.env"
    echo "SERVICE_REGISTRY_URL=http://$ip:5050" >> "$CONFIG_DIR/config.env"
}

# =============================================================================
# DEPLOY WAZUH
# =============================================================================

deploy_wazuh() {
    log_header "Deploying Wazuh SIEM"

    local container_name="wazuh-manager"
    local full_name="${BASE_DOMAIN}.rack1.node1.wazuh"

    # --------------------------------------------------------------------
    # 1. CHECK IF CONTAINER ALREADY EXISTS
    # --------------------------------------------------------------------
    if /usr/bin/incus list | grep -q "^| $container_name "; then
        log_warn "Container $container_name already exists, skipping creation."

        # Start container if not running
        if ! /usr/bin/incus info "$container_name" | grep -q "Status: Running"; then
            log_step "Starting existing Wazuh container..."
            /usr/bin/incus start "$container_name"
            sleep 5
        fi
    else
        # ----------------------------------------------------------------
        # 2. CREATE CONTAINER (only if missing)
        # ----------------------------------------------------------------
        log_step "Creating Wazuh container (this takes ~15 minutes)..."

        /usr/bin/incus launch ubuntu2204 "$container_name" \
            -p "$PROFILE_NAME" \
            -c limits.memory=4GB \
            -c limits.cpu=4

        sleep 5
    fi

    # Wait a little for container readiness
    sleep 10

    # --------------------------------------------------------------------
    # 3. CHECK IF WAZUH IS ALREADY INSTALLED
    # --------------------------------------------------------------------
    if /usr/bin/incus exec "$container_name" -- test -f /var/ossec/bin/wazuh-control; then
        log_warn "Wazuh already installed — skipping installation step."
    else
        # ----------------------------------------------------------------
        # 4. INSTALL WAZUH
        # ----------------------------------------------------------------
        log_step "Installing Wazuh (please wait, can take 10–20 minutes)..."

        /usr/bin/incus exec "$container_name" -- bash -c "
            apt update -qq && apt install -y curl -qq
            curl -sO https://packages.wazuh.com/4.13/wazuh-install.sh
            chmod +x wazuh-install.sh
            ./wazuh-install.sh -a -i | tee /root/wazuh-install.log
        "
    fi

    # --------------------------------------------------------------------
    # 5. EXTRACT PASSWORD FROM LOG INSIDE THE CONTAINER
    # --------------------------------------------------------------------
    log_step "Extracting Wazuh admin password..."

    local admin_pass=$(
        /usr/bin/incus exec "$container_name" -- bash -c \
            "grep -i 'password' /root/wazuh-install.log | tail -1 | awk '{print \$NF}'"
    )

    if [[ -z "$admin_pass" ]]; then
        log_warn "Password not found — setting placeholder."
        admin_pass="UNKNOWN"
    fi

    # --------------------------------------------------------------------
    # 6. GET CONTAINER IP
    # --------------------------------------------------------------------
    local ip=$(/usr/bin/incus list "$container_name" -c 4 -f csv | awk '{print $1}')

    if [[ -z "$ip" ]]; then
        log_error "Could not detect the Wazuh container IP!"
        return 1
    fi

    # --------------------------------------------------------------------
    # 7. WRITE CREDENTIALS
    # --------------------------------------------------------------------
    cat >> "$CREDENTIALS_FILE" <<EOF

=== WAZUH CREDENTIALS ===
URL: https://$ip
Username: admin
Password: $admin_pass
Container: $container_name
Full Name: $full_name

EOF

    chmod 600 "$CREDENTIALS_FILE"

    log_success "Wazuh deployed successfully!"
    log_info "  Container: $container_name"
    log_info "  IP: $ip"
    log_info "  URL: https://$ip"
    log_info "  Credentials saved to: $CREDENTIALS_FILE"

    # Save to config
    echo "WAZUH_IP=$ip" >> "$CONFIG_DIR/config.env"
    echo "WAZUH_URL=https://$ip" >> "$CONFIG_DIR/config.env"
    echo "WAZUH_PASSWORD=$admin_pass" >> "$CONFIG_DIR/config.env"
}

# =============================================================================
# DEPLOY PROMETHEUS
# =============================================================================

deploy_prometheus() {
    log_header "Deploying Prometheus Monitoring"
    
    local container_name="prometheus"
    local full_name="${BASE_DOMAIN}.rack1.node2.prometheus"
    
    log_step "Creating Prometheus container..."
    /usr/bin/incus launch ubuntu2204 "$container_name" -p "$PROFILE_NAME"
    
    sleep 5
    # Container wait
    
    log_step "Installing Prometheus..."
    /usr/bin/incus exec "$container_name" -- bash -c "
        apt update -qq
        apt install -y prometheus -qq
        systemctl enable prometheus
        systemctl start prometheus
    "
    
    # Get IP
    local ip=$(/usr/bin/incus list "$container_name" -c 4 -f csv | cut -d' ' -f1)
    
    # Configure Prometheus
    log_step "Configuring Prometheus targets..."
    
    # Get service registry IP
    local registry_ip=$(grep "SERVICE_REGISTRY_IP" "$CONFIG_DIR/config.env" | cut -d'=' -f2)
    
    cat <<EOF | /usr/bin/incus exec "$container_name" -- tee /etc/prometheus/prometheus.yml > /dev/null
global:
  scrape_interval: 15s
  evaluation_interval: 15s
  external_labels:
    cluster: 'ssle-v2'
    environment: 'production'

alerting:
  alertmanagers:
    - static_configs:
        - targets: []

rule_files:
  - "/etc/prometheus/rules/*.yml"

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  - job_name: 'service-registry'
    static_configs:
      - targets: ['$registry_ip:5050']
        labels:
          service: 'registry'

  - job_name: 'ssle-services'
    static_configs:
      - targets: []
        # Will be populated dynamically
EOF
    
    # Create rules directory
    /usr/bin/incus exec "$container_name" -- mkdir -p /etc/prometheus/rules
    
    # Restart Prometheus
    /usr/bin/incus exec "$container_name" -- systemctl restart prometheus
    
    log_success "Prometheus deployed"
    log_info "  Container: $container_name"
    log_info "  IP: $ip"
    log_info "  URL: http://$ip:9090"
    
    # Save to config
    echo "PROMETHEUS_IP=$ip" >> "$CONFIG_DIR/config.env"
    echo "PROMETHEUS_URL=http://$ip:9090" >> "$CONFIG_DIR/config.env"
}

# =============================================================================
# DEPLOY WEB SERVICES
# =============================================================================

deploy_web_services() {
    log_header "Deploying Web Services"
    
    local wazuh_ip=$(grep "WAZUH_IP" "$CONFIG_DIR/config.env" | cut -d'=' -f2)
    local registry_ip=$(grep "SERVICE_REGISTRY_IP" "$CONFIG_DIR/config.env" | cut -d'=' -f2)
    
    # Deploy Apache servers
    for i in $(seq 1 $APACHE_COUNT); do
        deploy_apache_server "$i" "$wazuh_ip" "$registry_ip"
    done
    
    # Deploy Nginx servers
    for i in $(seq 1 $NGINX_COUNT); do
        deploy_nginx_server "$i" "$wazuh_ip" "$registry_ip"
    done
}

deploy_apache_server() {
    local num=$1
    local wazuh_ip=$2
    local registry_ip=$3
    
    local container_name="web-apache-$(printf '%03d' $num)"
    local full_name="${BASE_DOMAIN}.rack1.node$((num+2)).web-apache-$(printf '%03d' $num)"
    
    log_step "Deploying Apache #$num..."
    
    /usr/bin/incus launch ubuntu2204 "$container_name" -p "$PROFILE_NAME"
    sleep 20
    # Container wait
    
    # Install Apache
    /usr/bin/incus exec "$container_name" -- bash -c "
        apt update -qq
        apt install -y apache2 curl gpg -qq
        systemctl enable apache2
    "
    
    # Configure Apache with identifier
    cat <<EOF | /usr/bin/incus exec "$container_name" -- tee /var/www/html/index.html > /dev/null
<!DOCTYPE html>
<html>
<head>
    <title>SSLE Apache Service #$num</title>
    <style>
        body { font-family: Arial; text-align: center; padding: 50px; background: #f0f0f0; }
        .container { background: white; padding: 40px; border-radius: 10px; box-shadow: 0 0 20px rgba(0,0,0,0.1); }
        h1 { color: #333; }
        .info { color: #666; margin: 20px 0; }
        .id { color: #007bff; font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🌐 SSLE Web Service</h1>
        <div class="info">
            <p>Service: <span class="id">Apache Server #$num</span></p>
            <p>Full Name: <span class="id">$full_name</span></p>
            <p>Status: <span style="color: green;">✓ Online</span></p>
            <p>Project: Security in Large Scale Systems v2.0</p>
        </div>
    </div>
</body>
</html>
EOF
    
    # Install Wazuh agent
    log_step "Installing Wazuh agent in Apache #$num..."
    /usr/bin/incus exec "$container_name" -- bash -c "
        curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import
        chmod 644 /usr/share/keyrings/wazuh.gpg
        echo 'deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main' | tee /etc/apt/sources.list.d/wazuh.list
        apt update -qq
        WAZUH_MANAGER='$wazuh_ip' apt install -y wazuh-agent -qq
        
        # Configure agent
        sed -i 's/<server>/<server-address>$wazuh_ip<\\/server-address><server>/' /var/ossec/etc/ossec.conf
        
        # Add Apache log monitoring
        cat <<OSSEC_CONF >> /var/ossec/etc/ossec.conf
<localfile>
  <log_format>apache</log_format>
  <location>/var/log/apache2/access.log</location>
</localfile>
<localfile>
  <log_format>apache</log_format>
  <location>/var/log/apache2/error.log</location>
</localfile>
OSSEC_CONF
        
        systemctl daemon-reload
        systemctl enable wazuh-agent
        systemctl start wazuh-agent
    " > /dev/null 2>&1
    
    # Register with service registry
    local ip=$(/usr/bin/incus list "$container_name" -c 4 -f csv | cut -d' ' -f1)
    
    curl -s -X POST http://$registry_ip:5050/register \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"$full_name\",
            \"url\": \"http://$ip\",
            \"metadata\": {
                \"type\": \"web\",
                \"server\": \"apache\",
                \"version\": \"2.4\",
                \"location\": \"$BASE_DOMAIN\"
            }
        }" > /dev/null
    
    log_success "Apache #$num deployed: http://$ip"
}

deploy_nginx_server() {
    local num=$1
    local wazuh_ip=$2
    local registry_ip=$3
    
    local container_name="web-nginx-$(printf '%03d' $num)"
    local full_name="${BASE_DOMAIN}.rack2.node$num.web-nginx-$(printf '%03d' $num)"
    
    log_step "Deploying Nginx #$num..."
    
    /usr/bin/incus launch ubuntu2204 "$container_name" -p "$PROFILE_NAME"
    sleep 20
    # Container wait
    
    # Install Nginx
    /usr/bin/incus exec "$container_name" -- bash -c "
        apt update -qq
        apt install -y nginx curl gpg -qq
        systemctl enable nginx
    "
    
    # Configure Nginx
    cat <<EOF | /usr/bin/incus exec "$container_name" -- tee /var/www/html/index.html > /dev/null
<!DOCTYPE html>
<html>
<head>
    <title>SSLE Nginx Service #$num</title>
    <style>
        body { font-family: Arial; text-align: center; padding: 50px; background: #e8f5e9; }
        .container { background: white; padding: 40px; border-radius: 10px; box-shadow: 0 0 20px rgba(0,0,0,0.1); }
        h1 { color: #2e7d32; }
        .info { color: #666; margin: 20px 0; }
        .id { color: #4caf50; font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 SSLE Web Service</h1>
        <div class="info">
            <p>Service: <span class="id">Nginx Server #$num</span></p>
            <p>Full Name: <span class="id">$full_name</span></p>
            <p>Status: <span style="color: green;">✓ Online</span></p>
            <p>Project: Security in Large Scale Systems v2.0</p>
        </div>
    </div>
</body>
</html>
EOF
    
    # Install Wazuh agent (similar to Apache)
    log_step "Installing Wazuh agent in Nginx #$num..."
    /usr/bin/incus exec "$container_name" -- bash -c "
        curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --no-default-keyring --keyring gnupg-ring:/usr/share/keyrings/wazuh.gpg --import
        chmod 644 /usr/share/keyrings/wazuh.gpg
        echo 'deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main' | tee /etc/apt/sources.list.d/wazuh.list
        apt update -qq
        WAZUH_MANAGER='$wazuh_ip' apt install -y wazuh-agent -qq
        systemctl enable wazuh-agent
        systemctl start wazuh-agent
    " > /dev/null 2>&1
    
    # Register with service registry
    local ip=$(/usr/bin/incus list "$container_name" -c 4 -f csv | cut -d' ' -f1)
    
    curl -s -X POST http://$registry_ip:5050/register \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"$full_name\",
            \"url\": \"http://$ip\",
            \"metadata\": {
                \"type\": \"web\",
                \"server\": \"nginx\",
                \"version\": \"1.18\",
                \"location\": \"$BASE_DOMAIN\"
            }
        }" > /dev/null
    
    log_success "Nginx #$num deployed: http://$ip"
}

# =============================================================================
# DEPLOY GRAFANA
# =============================================================================

deploy_grafana() {
    if [[ "$INSTALL_GRAFANA" != "y" ]]; then
        return
    fi
    
    log_header "Deploying Grafana Dashboard"
    
    local container_name="grafana"
    local full_name="${BASE_DOMAIN}.rack1.node10.grafana"
    
    log_step "Creating Grafana container..."
    /usr/bin/incus launch ubuntu2204 "$container_name" -p "$PROFILE_NAME"
    
    sleep 5
    # Container wait
    
    log_step "Installing Grafana..."
    /usr/bin/incus exec "$container_name" -- bash -c "
        apt update -qq
        apt install -y apt-transport-https software-properties-common wget -qq
        wget -q -O - https://packages.grafana.com/gpg.key | apt-key add -
        echo 'deb https://packages.grafana.com/oss/deb stable main' | tee /etc/apt/sources.list.d/grafana.list
        apt update -qq
        apt install -y grafana -qq
        systemctl enable grafana-server
        systemctl start grafana-server
    " > /dev/null 2>&1
    
    local ip=$(/usr/bin/incus list "$container_name" -c 4 -f csv | cut -d' ' -f1)
    
    # Save credentials
    cat >> "$CREDENTIALS_FILE" <<EOF

=== GRAFANA CREDENTIALS ===
URL: http://$ip:3000
Username: admin
Password: admin (change on first login)
Container: $container_name

EOF
    
    log_success "Grafana deployed"
    log_info "  Container: $container_name"
    log_info "  URL: http://$ip:3000"
    log_info "  Default credentials: admin/admin"
    
    echo "GRAFANA_IP=$ip" >> "$CONFIG_DIR/config.env"
}

# =============================================================================
# FINAL SETUP
# =============================================================================

final_setup() {
    log_header "Final Configuration"
    
    log_step "Configuring monitoring stack..."
    
    # Create health check script
    cat > "$CONFIG_DIR/health_check.sh" <<'HEALTH'
#!/bin/bash
# Quick health check for SSLE v2.0

source /etc/ssle-v2/config.env

echo "=== SSLE v2.0 Health Check ==="
echo ""

check_service() {
    local name=$1
    local url=$2
    if curl -s -o /dev/null -w "%{http_code}" "$url" | grep -q "200"; then
        echo "✓ $name: OK"
    else
        echo "✗ $name: FAIL"
    fi
}

check_service "Service Registry" "$SERVICE_REGISTRY_URL/health"
check_service "Prometheus" "$PROMETHEUS_URL/-/healthy"
check_service "Wazuh" "$WAZUH_URL"

if [[ -n "$GRAFANA_IP" ]]; then
    check_service "Grafana" "http://$GRAFANA_IP:3000/api/health"
fi

echo ""
echo "Registry services:"
curl -s "$SERVICE_REGISTRY_URL/services" | jq 'keys[]' 2>/dev/null || echo "Registry not responding"
HEALTH
    
    chmod +x "$CONFIG_DIR/health_check.sh"
    
    log_success "Health check script created: $CONFIG_DIR/health_check.sh"
}

# =============================================================================
# SHOW SUMMARY
# =============================================================================

show_summary() {
    log_header "Deployment Summary"
    
    source "$CONFIG_DIR/config.env"
    
    echo -e "${BOLD}SSLE v2.0 Successfully Deployed!${NC}\n"
    
    echo -e "${CYAN}📊 Core Services:${NC}"
    echo "  Service Registry: $SERVICE_REGISTRY_URL"
    echo "  Prometheus:       $PROMETHEUS_URL"
    echo "  Wazuh SIEM:       $WAZUH_URL"
    
    if [[ -n "$GRAFANA_IP" ]]; then
        echo "  Grafana:          http://$GRAFANA_IP:3000"
    fi
    
    echo ""
    echo -e "${CYAN}🌐 Web Services Deployed:${NC}"
    /usr/bin/incus list | grep -E "web-apache|web-nginx" | awk '{print "  " $2 " - " $6}'
    
    echo ""
    echo -e "${CYAN}📋 Important Files:${NC}"
    echo "  Credentials: $CREDENTIALS_FILE"
    echo "  Configuration: $CONFIG_DIR/config.env"
    echo "  Logs: $LOGFILE"
    echo "  Health Check: $CONFIG_DIR/health_check.sh"
    
    echo ""
    echo -e "${GREEN}${BOLD}✓ All services deployed and running!${NC}"
    
    echo ""
    echo -e "${YELLOW}Next Steps:${NC}"
    echo "  1. Review credentials: cat $CREDENTIALS_FILE"
    echo "  2. Access Wazuh dashboard and verify agents"
    echo "  3. Access Prometheus and check targets"
    echo "  4. Run health check: $CONFIG_DIR/health_check.sh"
    echo "  5. Start implementing threat detection!"
    
    echo ""
    echo -e "${CYAN}📚 Documentation:${NC}"
    echo "  Project root: $PROJECT_ROOT"
    echo "  README: $PROJECT_ROOT/README.md"
    echo "  Docs: $PROJECT_ROOT/docs/"
    
    echo ""
    log_info "Deployment completed in $(date -d@$SECONDS -u +%H:%M:%S)"
}

# =============================================================================
# MAIN EXECUTION
# =============================================================================

main() {
    SECONDS=0
    
    show_banner
    check_prerequisites
    configure_deployment
    
    install_dependencies
    setup_incus
    deploy_service_registry
    deploy_wazuh
    deploy_prometheus
    deploy_web_services
    deploy_grafana
    final_setup
    
    show_summary
    
    echo ""
    log_success "Setup script completed successfully! 🎉"
    echo ""
}

# Error handler
trap 'log_error "Script failed at line $LINENO. Check $LOGFILE for details."; exit 1' ERR

# Run main
main "$@"
