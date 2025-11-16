#!/usr/bin/env python3
"""
Script para gerar diagramas para o relatório SSLE
Requer: pip install matplotlib numpy pillow
"""

import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch, Rectangle, FancyArrowPatch
import numpy as np

# Criar diretório para figuras
import os
os.makedirs('figures', exist_ok=True)

# ============================================================================
# DIAGRAMA 1: ARQUITETURA DO SISTEMA
# ============================================================================

def create_architecture_diagram():
    fig, ax = plt.subplots(1, 1, figsize=(14, 10))
    ax.set_xlim(0, 14)
    ax.set_ylim(0, 10)
    ax.axis('off')
    
    # Título
    ax.text(7, 9.5, 'SSLE v2.0 - Arquitetura do Sistema', 
            ha='center', fontsize=16, fontweight='bold')
    
    # Rede (background)
    network = FancyBboxPatch((0.5, 0.5), 13, 8, 
                             boxstyle="round,pad=0.1", 
                             edgecolor='blue', facecolor='lightblue', 
                             alpha=0.2, linewidth=2)
    ax.add_patch(network)
    ax.text(7, 8.2, 'Rede: 10.100.0.0/24', ha='center', fontsize=10)
    
    # Componentes (caixas)
    components = [
        # (x, y, width, height, nome, ip, cor)
        (1, 6, 2, 1.2, 'Service\nRegistry', '10.100.0.40', 'lightgreen'),
        (4, 6, 2, 1.2, 'Wazuh\nManager', '10.100.0.231', 'salmon'),
        (7, 6, 2, 1.2, 'Prometheus', '10.100.0.248', 'lightyellow'),
        (10, 6, 2, 1.2, 'Grafana', '10.100.0.156', 'lightcyan'),
        (1, 3, 2, 1.2, 'Apache #1', '10.100.0.108', 'wheat'),
        (4, 3, 2, 1.2, 'Apache #2', '10.100.0.212', 'wheat'),
        (7, 3, 2, 1.2, 'Nginx #1', '10.100.0.216', 'wheat'),
    ]
    
    boxes = {}
    for x, y, w, h, name, ip, color in components:
        box = FancyBboxPatch((x, y), w, h, 
                            boxstyle="round,pad=0.05", 
                            edgecolor='black', facecolor=color, 
                            linewidth=1.5)
        ax.add_patch(box)
        ax.text(x + w/2, y + h/2 + 0.2, name, ha='center', fontsize=9, fontweight='bold')
        ax.text(x + w/2, y + h/2 - 0.2, ip, ha='center', fontsize=7, style='italic')
        boxes[name.replace('\n', ' ')] = (x + w/2, y + h/2)
    
    # Setas (conexões)
    arrow_props = dict(arrowstyle='->', lw=1.5, color='darkblue')
    
    # Service Registry -> Web Services
    for target in ['Apache #1', 'Apache #2', 'Nginx #1']:
        ax.annotate('', xy=(boxes[target][0], boxes[target][1] + 0.6),
                   xytext=(boxes['Service Registry'][0], boxes['Service Registry'][1] - 0.6),
                   arrowprops=dict(arrowstyle='->', lw=1, color='green', alpha=0.6))
    
    # Web Services -> Wazuh Manager
    for source in ['Apache #1', 'Apache #2', 'Nginx #1']:
        ax.annotate('', xy=(boxes['Wazuh Manager'][0], boxes['Wazuh Manager'][1] - 0.6),
                   xytext=(boxes[source][0], boxes[source][1] + 0.6),
                   arrowprops=dict(arrowstyle='->', lw=1, color='red', alpha=0.6))
    
    # Prometheus -> Service Registry
    ax.annotate('', xy=(boxes['Service Registry'][0] + 1, boxes['Service Registry'][1]),
               xytext=(boxes['Prometheus'][0] - 1, boxes['Prometheus'][1]),
               arrowprops=arrow_props)
    
    # Prometheus -> Grafana
    ax.annotate('', xy=(boxes['Grafana'][0] - 1, boxes['Grafana'][1]),
               xytext=(boxes['Prometheus'][0] + 1, boxes['Prometheus'][1]),
               arrowprops=arrow_props)
    
    # Legenda
    legend_elements = [
        mpatches.Patch(facecolor='lightgreen', edgecolor='black', label='Service Registry'),
        mpatches.Patch(facecolor='salmon', edgecolor='black', label='SIEM (Wazuh)'),
        mpatches.Patch(facecolor='lightyellow', edgecolor='black', label='Monitoring'),
        mpatches.Patch(facecolor='wheat', edgecolor='black', label='Web Services'),
    ]
    ax.legend(handles=legend_elements, loc='lower center', ncol=4, fontsize=9)
    
    plt.tight_layout()
    plt.savefig('figures/architecture_diagram.png', dpi=300, bbox_inches='tight')
    print("✓ Criado: figures/architecture_diagram.png")
    plt.close()

# ============================================================================
# DIAGRAMA 2: MÉTRICAS PROMETHEUS (SIMULADO)
# ============================================================================

def create_prometheus_metrics_graph():
    fig, (ax1, ax2) = plt.subplots(2, 1, figsize=(12, 8))
    
    # Simular dados
    time = np.linspace(0, 60, 100)
    
    # Gráfico 1: Services Registered
    services = np.ones(100) * 3
    ax1.plot(time, services, 'g-', linewidth=2, label='Services Registered')
    ax1.fill_between(time, 0, services, alpha=0.3, color='green')
    ax1.set_ylabel('Count', fontsize=12)
    ax1.set_title('Services Registered Total', fontsize=14, fontweight='bold')
    ax1.grid(True, alpha=0.3)
    ax1.legend()
    ax1.set_ylim(0, 5)
    
    # Gráfico 2: Registration Requests Rate
    requests = np.sin(time/10) * 2 + 5 + np.random.normal(0, 0.5, 100)
    requests = np.maximum(requests, 0)
    ax2.plot(time, requests, 'b-', linewidth=2, label='Success')
    ax2.fill_between(time, 0, requests, alpha=0.3, color='blue')
    ax2.set_xlabel('Time (seconds)', fontsize=12)
    ax2.set_ylabel('Requests/sec', fontsize=12)
    ax2.set_title('Registration Requests Rate', fontsize=14, fontweight='bold')
    ax2.grid(True, alpha=0.3)
    ax2.legend()
    
    plt.tight_layout()
    plt.savefig('figures/prometheus_metrics_example.png', dpi=300, bbox_inches='tight')
    print("✓ Criado: figures/prometheus_metrics_example.png")
    plt.close()

# ============================================================================
# DIAGRAMA 3: HTTP FLOOD (SIMULADO)
# ============================================================================

def create_ddos_graph():
    fig, ax = plt.subplots(1, 1, figsize=(12, 6))
    
    time = np.linspace(0, 120, 200)
    
    # Tráfego normal
    normal = np.random.normal(50, 5, 100)
    
    # Ataque DDoS
    attack = np.random.normal(250, 20, 100)
    
    # Combinar
    traffic = np.concatenate([normal, attack])
    
    # Plot
    colors = ['green'] * 100 + ['red'] * 100
    ax.scatter(time, traffic, c=colors, alpha=0.6, s=20)
    ax.axvline(x=60, color='red', linestyle='--', linewidth=2, label='Attack Start')
    ax.axhline(y=200, color='orange', linestyle='--', linewidth=2, label='Alert Threshold')
    
    ax.set_xlabel('Time (seconds)', fontsize=12)
    ax.set_ylabel('Requests per second', fontsize=12)
    ax.set_title('HTTP Flood Attack Detection', fontsize=14, fontweight='bold')
    ax.grid(True, alpha=0.3)
    ax.legend()
    
    # Annotations
    ax.annotate('Normal Traffic', xy=(30, 50), fontsize=10, 
                bbox=dict(boxstyle='round', facecolor='lightgreen', alpha=0.7))
    ax.annotate('DDoS Attack!', xy=(90, 250), fontsize=10, fontweight='bold',
                bbox=dict(boxstyle='round', facecolor='lightcoral', alpha=0.7))
    
    plt.tight_layout()
    plt.savefig('figures/ddos_prometheus_graph.png', dpi=300, bbox_inches='tight')
    print("✓ Criado: figures/ddos_prometheus_graph.png")
    plt.close()

# ============================================================================
# DIAGRAMA 4: WAZUH ALERTS SIMULADO
# ============================================================================

def create_wazuh_alerts_timeline():
    fig, ax = plt.subplots(1, 1, figsize=(14, 6))
    
    # Simular alertas
    alert_times = [5, 12, 18, 25, 32, 45, 58, 67, 75, 88]
    alert_types = ['Shellshock', 'SSH Brute', 'Shellshock', 'HTTP Flood', 
                   'SSH Brute', 'Shellshock', 'SSH Brute', 'Shellshock',
                   'HTTP Flood', 'SSH Brute']
    alert_levels = [15, 10, 15, 10, 12, 15, 10, 15, 10, 12]
    
    colors_map = {'Shellshock': 'red', 'SSH Brute': 'orange', 'HTTP Flood': 'yellow'}
    colors = [colors_map[t] for t in alert_types]
    
    # Plot timeline
    ax.scatter(alert_times, alert_levels, c=colors, s=200, alpha=0.7, edgecolors='black', linewidth=2)
    
    # Labels
    for i, (t, level, alert) in enumerate(zip(alert_times, alert_levels, alert_types)):
        ax.annotate(alert, xy=(t, level), xytext=(t, level+1.5), 
                   ha='center', fontsize=8, rotation=45)
    
    ax.set_xlabel('Time (minutes)', fontsize=12)
    ax.set_ylabel('Alert Level', fontsize=12)
    ax.set_title('Wazuh Alerts Timeline', fontsize=14, fontweight='bold')
    ax.set_ylim(5, 20)
    ax.set_xlim(0, 100)
    ax.grid(True, alpha=0.3, axis='y')
    
    # Severity zones
    ax.axhspan(5, 7, alpha=0.1, color='green', label='Low')
    ax.axhspan(7, 10, alpha=0.1, color='yellow', label='Medium')
    ax.axhspan(10, 13, alpha=0.1, color='orange', label='High')
    ax.axhspan(13, 20, alpha=0.1, color='red', label='Critical')
    
    ax.legend(loc='upper left')
    
    plt.tight_layout()
    plt.savefig('figures/wazuh_alerts_timeline.png', dpi=300, bbox_inches='tight')
    print("✓ Criado: figures/wazuh_alerts_timeline.png")
    plt.close()

# ============================================================================
# DIAGRAMA 5: DETECTION RATE PIE CHART
# ============================================================================

def create_detection_pie_chart():
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12, 5))
    
    # Detection Rate
    labels1 = ['Detected\n(58)', 'Missed\n(0)']
    sizes1 = [58, 0]
    colors1 = ['#90EE90', '#FFB6C6']
    explode1 = (0.1, 0)
    
    ax1.pie(sizes1, explode=explode1, labels=labels1, colors=colors1,
            autopct='%1.0f%%', shadow=True, startangle=90, textprops={'fontsize': 12})
    ax1.set_title('Detection Rate\n(All Threats)', fontsize=14, fontweight='bold')
    
    # By Threat Type
    labels2 = ['Shellshock\n(8)', 'SSH Brute\n(50)']
    sizes2 = [8, 50]
    colors2 = ['#FFB6C1', '#87CEEB']
    explode2 = (0.05, 0.05)
    
    ax2.pie(sizes2, explode=explode2, labels=labels2, colors=colors2,
            autopct='%1.0f%%', shadow=True, startangle=45, textprops={'fontsize': 12})
    ax2.set_title('Attacks by Type\n(Total: 58)', fontsize=14, fontweight='bold')
    
    plt.tight_layout()
    plt.savefig('figures/detection_rate_chart.png', dpi=300, bbox_inches='tight')
    print("✓ Criado: figures/detection_rate_chart.png")
    plt.close()

# ============================================================================
# MAIN
# ============================================================================

if __name__ == '__main__':
    print("=" * 60)
    print("  Gerando Diagramas para Relatório SSLE v2.0")
    print("=" * 60)
    print()
    
    create_architecture_diagram()
    create_prometheus_metrics_graph()
    create_ddos_graph()
    create_wazuh_alerts_timeline()
    create_detection_pie_chart()
    
    print()
    print("=" * 60)
    print("  ✅ Todos os diagramas criados com sucesso!")
    print("  📁 Localização: ./figures/")
    print("=" * 60)
    print()
    print("Diagramas criados:")
    print("  1. architecture_diagram.png")
    print("  2. prometheus_metrics_example.png")
    print("  3. ddos_prometheus_graph.png")
    print("  4. wazuh_alerts_timeline.png")
    print("  5. detection_rate_chart.png")
    print()
    print("Agora adiciona estes diagramas + os teus screenshots ao relatório!")