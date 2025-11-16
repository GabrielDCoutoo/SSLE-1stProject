#!/usr/bin/env python3
"""
Service Health Exporter para Prometheus
Projeto SSLE - Monitorização de Serviços

Este exporter monitoriza:
- Disponibilidade (UP/DOWN)
- Tempo de resposta
- Código HTTP status
- Uso de CPU e memória (via cAdvisor/container stats)
"""

from prometheus_client import start_http_server, Gauge, Counter, Histogram
import requests
import time
import subprocess
import json
import sys
import signal
from datetime import datetime
from typing import List, Dict

# =============================================================================
# CONFIGURAÇÃO
# =============================================================================

# Lista de serviços a monitorizar
SERVICES = [
    {
        'name': 'web-apache-pt-001',
        'url': 'http://10.100.0.20',
        'container': 'web-apache-pt-001',
        'check_interval': 15,
        'timeout': 5
    },
    {
        'name': 'web-apache-pt-002', 
        'url': 'http://10.100.0.21',
        'container': 'web-apache-pt-002',
        'check_interval': 15,
        'timeout': 5
    },
    # Adicionar mais serviços conforme necessário
]

# =============================================================================
# MÉTRICAS PROMETHEUS
# =============================================================================

# Disponibilidade
service_up = Gauge(
    'service_up',
    'Service availability (1=up, 0=down)',
    ['service_name', 'service_url', 'location']
)

# Tempo de resposta
service_response_time = Histogram(
    'service_response_time_seconds',
    'HTTP response time in seconds',
    ['service_name', 'service_url'],
    buckets=[0.1, 0.25, 0.5, 1.0, 2.5, 5.0, 10.0]
)

# Status HTTP
service_status_code = Gauge(
    'service_http_status_code',
    'HTTP status code returned',
    ['service_name', 'service_url']
)

# Contador de requests
requests_total = Counter(
    'service_requests_total',
    'Total HTTP requests made',
    ['service_name', 'service_url', 'status']
)

# Contador de erros
errors_total = Counter(
    'service_errors_total',
    'Total errors encountered',
    ['service_name', 'error_type']
)

# Container stats
container_cpu_usage = Gauge(
    'container_cpu_usage_percent',
    'CPU usage percentage',
    ['container_name']
)

container_memory_usage = Gauge(
    'container_memory_usage_bytes',
    'Memory usage in bytes',
    ['container_name']
)

# =============================================================================
# FUNÇÕES DE VERIFICAÇÃO
# =============================================================================

def check_http_service(service: Dict) -> Dict:
    """
    Verifica saúde de um serviço HTTP
    
    Returns:
        dict com status, response_time, status_code
    """
    result = {
        'up': False,
        'response_time': 0,
        'status_code': 0,
        'error': None
    }
    
    try:
        start = time.time()
        response = requests.get(
            service['url'],
            timeout=service.get('timeout', 5),
            allow_redirects=True
        )
        duration = time.time() - start
        
        result['up'] = True
        result['response_time'] = duration
        result['status_code'] = response.status_code
        
        # Atualizar métricas
        location = service['name'].split('-')[-2] if len(service['name'].split('-')) > 2 else 'unknown'
        
        service_up.labels(
            service_name=service['name'],
            service_url=service['url'],
            location=location
        ).set(1)
        
        service_response_time.labels(
            service_name=service['name'],
            service_url=service['url']
        ).observe(duration)
        
        service_status_code.labels(
            service_name=service['name'],
            service_url=service['url']
        ).set(response.status_code)
        
        requests_total.labels(
            service_name=service['name'],
            service_url=service['url'],
            status='success'
        ).inc()
        
    except requests.exceptions.Timeout:
        result['error'] = 'timeout'
        _update_down_metrics(service)
        errors_total.labels(
            service_name=service['name'],
            error_type='timeout'
        ).inc()
        
    except requests.exceptions.ConnectionError:
        result['error'] = 'connection_error'
        _update_down_metrics(service)
        errors_total.labels(
            service_name=service['name'],
            error_type='connection'
        ).inc()
        
    except Exception as e:
        result['error'] = str(e)
        _update_down_metrics(service)
        errors_total.labels(
            service_name=service['name'],
            error_type='unknown'
        ).inc()
    
    return result

def _update_down_metrics(service: Dict):
    """Atualiza métricas quando serviço está down"""
    location = service['name'].split('-')[-2] if len(service['name'].split('-')) > 2 else 'unknown'
    
    service_up.labels(
        service_name=service['name'],
        service_url=service['url'],
        location=location
    ).set(0)
    
    service_status_code.labels(
        service_name=service['name'],
        service_url=service['url']
    ).set(0)
    
    requests_total.labels(
        service_name=service['name'],
        service_url=service['url'],
        status='error'
    ).inc()

def get_container_stats(container_name: str) -> Dict:
    """
    Obtém estatísticas de uso de recursos do container via Incus
    
    Returns:
        dict com cpu_usage, memory_usage
    """
    try:
        # Obter info do container
        result = subprocess.run(
            ['incus', 'info', container_name, '--format', 'json'],
            capture_output=True,
            text=True,
            timeout=5
        )
        
        if result.returncode == 0:
            data = json.loads(result.stdout)
            
            # Extrair CPU e memória se disponível
            cpu = 0
            memory = 0
            
            if 'state' in data:
                state = data['state']
                
                # CPU (se disponível)
                if 'cpu' in state and 'usage' in state['cpu']:
                    cpu = state['cpu']['usage']
                
                # Memória
                if 'memory' in state and 'usage' in state['memory']:
                    memory = state['memory']['usage']
            
            # Atualizar métricas
            if cpu > 0:
                container_cpu_usage.labels(container_name=container_name).set(cpu)
            
            if memory > 0:
                container_memory_usage.labels(container_name=container_name).set(memory)
            
            return {'cpu': cpu, 'memory': memory}
    
    except Exception as e:
        print(f"Error getting stats for {container_name}: {e}")
    
    return {'cpu': 0, 'memory': 0}

# =============================================================================
# MAIN LOOP
# =============================================================================

class ServiceMonitor:
    """Monitor de serviços principal"""
    
    def __init__(self, services: List[Dict], port: int = 8000):
        self.services = services
        self.port = port
        self.running = True
        
        # Setup signal handlers
        signal.signal(signal.SIGINT, self._signal_handler)
        signal.signal(signal.SIGTERM, self._signal_handler)
    
    def _signal_handler(self, signum, frame):
        """Handle graceful shutdown"""
        print(f"\n[{datetime.now()}] Received signal {signum}, shutting down...")
        self.running = False
    
    def start(self):
        """Inicia o servidor de métricas e loop de monitorização"""
        print("="*60)
        print("  Service Health Exporter - Projeto SSLE")
        print("="*60)
        print(f"Listening on port: {self.port}")
        print(f"Metrics endpoint: http://localhost:{self.port}/metrics")
        print(f"Monitoring {len(self.services)} services:")
        for service in self.services:
            print(f"  - {service['name']}: {service['url']}")
        print("="*60)
        print()
        
        # Iniciar servidor HTTP
        start_http_server(self.port)
        
        # Loop de monitorização
        check_count = 0
        while self.running:
            check_count += 1
            print(f"[{datetime.now()}] Check #{check_count}")
            
            for service in self.services:
                # Verificar HTTP
                result = check_http_service(service)
                
                status_icon = "✓" if result['up'] else "✗"
                print(f"  {status_icon} {service['name']}: ", end='')
                
                if result['up']:
                    print(f"UP (HTTP {result['status_code']}, {result['response_time']:.3f}s)")
                else:
                    print(f"DOWN ({result['error']})")
                
                # Verificar stats do container
                if 'container' in service:
                    stats = get_container_stats(service['container'])
                    if stats['memory'] > 0:
                        print(f"    └─ Resources: {stats['memory']/1024/1024:.1f}MB RAM")
            
            print()
            
            # Aguardar próxima iteração
            time.sleep(15)
        
        print("[{datetime.now()}] Monitor stopped")

# =============================================================================
# ENTRY POINT
# =============================================================================

def main():
    """Entry point"""
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    
    monitor = ServiceMonitor(SERVICES, port=port)
    monitor.start()

if __name__ == '__main__':
    main()
