import time
import subprocess
import requests
import json
import sys
import os
import logging
from datetime import datetime

# Configuration
THRESHOLD_CPU = 80.0  # Restart if CPU > 80%
PROM_URL = os.getenv('PROMETHEUS_URL', 'http://10.100.0.248:9090')
INTERVAL = int(os.getenv('CHECK_INTERVAL', '30'))

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s [%(levelname)s] %(message)s',
    handlers=[logging.FileHandler('/var/log/ssle-v2/auto_healing.log'), logging.StreamHandler(sys.stdout)]
)

def get_cpu_usage(container_name):
    try:
        # PromQL query for CPU percentage
        query = f'container_cpu_usage_percent{{container_name="{container_name}"}}'
        response = requests.get(f"{PROM_URL}/api/v1/query", params={'query': query}, timeout=2)
        results = response.json()['data']['result']
        if results:
            return float(results[0]['value'][1])
        return 0.0
    except Exception as e:
        logging.debug(f"Could not fetch metrics for {container_name}: {e}")
        return 0.0

def check_connectivity(ip):
    try:
        return requests.get(f'http://{ip}', timeout=2).status_code == 200
    except:
        return False

def recover_service(container, reason):
    logging.warning(f'RECOVERY TRIGGERED: {container} Reason: {reason}')
    svc = 'apache2' if 'apache' in container else 'nginx'
    subprocess.run(['incus', 'exec', container, '--', 'systemctl', 'restart', svc])
    time.sleep(5)
    return check_connectivity(subprocess.getoutput(f'incus list {container} -c 4 --format csv').split(' ')[0])

def main():
    logging.info(f'Controller started. Monitoring every {INTERVAL}s...')
    
    while True:
        res = subprocess.run(['incus', 'list', '--format=json'], capture_output=True, text=True)
        containers = json.loads(res.stdout)
        
        for c in containers:
            name = c['name']
            if not any(x in name for x in ['apache', 'nginx']) or c['state']['status'] != 'Running':
                continue
            
            try:
                ip = c['state']['network']['eth0']['addresses'][0]['address']
                
                # 1. Check Connectivity (Pulse)
                if not check_connectivity(ip):
                    recover_service(name, "Service Down")
                    continue
                
                # 2. Check CPU Usage (Stress)
                cpu = get_cpu_usage(name)
                if cpu > THRESHOLD_CPU:
                    recover_service(name, f"High CPU Load ({cpu:.1f}%)")
                else:
                    logging.info(f'Service {name} is healthy (CPU: {cpu:.1f}%)')
                    
            except Exception as e:
                continue
                
        time.sleep(INTERVAL)

if __name__ == "__main__":
    main()
