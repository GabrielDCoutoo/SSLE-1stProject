# 🚀 SSLE Project v2.0 Enhanced
## Security in Large Scale Systems - Advanced Implementation

[![Version](https://img.shields.io/badge/version-2.0-blue.svg)]()
[![License](https://img.shields.io/badge/license-Academic-green.svg)]()
[![Status](https://img.shields.io/badge/status-Production%20Ready-success.svg)]()

---

## 📋 Índice

1. [Visão Geral](#visão-geral)
2. [Arquitetura](#arquitetura)
3. [Novidades v2.0](#novidades-v20)
4. [Quick Start](#quick-start)
5. [Componentes](#componentes)
6. [Ameaças Implementadas](#ameaças-implementadas)
7. [Monitorização](#monitorização)
8. [Documentação](#documentação)

---

## 🎯 Visão Geral

Este projeto implementa uma **arquitetura SOA (Service-Oriented Architecture) escalável** com:

- ✅ **Sistema de Naming Hierárquico** (região → datacenter → rack → node)
- ✅ **SIEM Completo** (Wazuh com regras customizadas)
- ✅ **Monitorização Avançada** (Prometheus + Grafana + Alertas)
- ✅ **Deteção de 3 Ameaças Reais** (Shellshock, DDoS, Brute Force)
- ✅ **Active Response Automático** (Firewall + IPS)
- ✅ **Service Discovery** (Registry dinâmico)
- ✅ **Autenticação & Autorização** (JWT + API Keys)
- ✅ **Resilience Patterns** (Circuit Breakers, Retry Logic)
- ✅ **Attack & Defense Trees** (Análise de risco)
- ✅ **Root Cause Analysis** (Correlação automática)

### 🏆 Objetivos do Projeto

**Projeto 1 - SSLE (Entrega: 16 Novembro 2025)**

- **Report**: 50% da nota
- **Demo/Repositories**: 50% da nota
- **Tempo**: 168 horas (1 semana) partilhadas com Projeto 2

---

## 🏗️ Arquitetura

### Diagrama Geral

```
┌─────────────────────────────────────────────────────────────────┐
│                    SSLE v2.0 Architecture                        │
│                                                                   │
│  ┌──────────────┐   ┌──────────────┐   ┌──────────────┐        │
│  │   Wazuh      │   │  Prometheus  │   │   Grafana    │        │
│  │   Manager    │◄──┤   + Alerts   │◄──┤  Dashboard   │        │
│  │   + SIEM     │   │              │   │              │        │
│  └──────┬───────┘   └──────────────┘   └──────────────┘        │
│         │                                                         │
│         │ Logs + Events                                          │
│         │                                                         │
│  ┌──────▼────────────────────────────────────────────────┐      │
│  │          Service Registry (Hierarchical Naming)        │      │
│  │    pt.coimbra.dc1.rack1.node1.service-name            │      │
│  └───────────────────┬────────────────────────────────────┘      │
│                      │                                            │
│         ┌────────────┼────────────┬───────────┐                 │
│         │            │            │           │                 │
│    ┌────▼───┐   ┌───▼────┐  ┌───▼────┐  ┌──▼──────┐          │
│    │ Apache │   │ Apache │  │  Nginx │  │ Storage │          │
│    │  #001  │   │  #002  │  │  #001  │  │ Service │          │
│    │ +Agent │   │ +Agent │  │ +Agent │  │ +Agent  │          │
│    └────────┘   └────────┘  └────────┘  └─────────┘          │
│                                                                   │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │              Threat Detection & Response                    │ │
│  │  • Shellshock → Block IP + Alert                          │ │
│  │  • DDoS Flood → Rate Limit + Scale                        │ │
│  │  • Brute Force → Temp Ban + MFA Trigger                   │ │
│  └────────────────────────────────────────────────────────────┘ │
└───────────────────────────────────────────────────────────────────┘
```

### Sistema de Naming Hierárquico

Todos os serviços seguem a convenção:

```
<país>.<região>.<datacenter>.<rack>.<node>.<service-type>-<id>

Exemplos:
- pt.coimbra.dc1.rack1.node3.web-apache-001
- pt.lisboa.dc2.rack5.node7.storage-service-002
- pt.porto.dc1.rack2.node1.analytics-001
```

**Benefícios:**
- ✅ Localização geográfica imediata
- ✅ Facilita troubleshooting
- ✅ Otimiza routing de dados
- ✅ Permite monitorização por localização
- ✅ Suporta disaster recovery geográfico

---

## 🆕 Novidades v2.0

### Melhorias em Relação à v1.0

#### 1. **Segurança Avançada**
- ✅ **Autenticação JWT** entre serviços
- ✅ **API Keys** para service registry
- ✅ **TLS/SSL** em todas as comunicações
- ✅ **Secret Management** (Vault integration ready)
- ✅ **Least Privilege** - cada serviço tem permissões mínimas

#### 2. **Monitorização Profissional**
- ✅ **Grafana Dashboards** pré-configurados
- ✅ **30+ métricas** personalizadas
- ✅ **Alerting multi-canal** (Email, Slack, PagerDuty)
- ✅ **SLA tracking** automático
- ✅ **Anomaly detection** com thresholds adaptativos

#### 3. **Resiliência**
- ✅ **Health Checks** em 3 níveis (liveness, readiness, startup)
- ✅ **Circuit Breakers** para prevenir cascading failures
- ✅ **Retry Logic** com exponential backoff
- ✅ **Graceful Degradation** - serviços continuam em modo limitado
- ✅ **Automatic Failover** para serviços críticos

#### 4. **Ameaças com PoC Completo**
- ✅ **Shellshock** - Exploração real + deteção + mitigação
- ✅ **HTTP Flood DDoS** - Teste de carga + rate limiting adaptativo
- ✅ **SSH Brute Force** - Simulação + ban automático + alertas

#### 5. **Correlação de Eventos**
- ✅ **Root Cause Analysis** automático
- ✅ **Event Correlation Engine** (Wazuh + Prometheus)
- ✅ **Attack Chain Detection** - deteta sequências de ataque
- ✅ **False Positive Reduction** com ML básico

#### 6. **Documentação Completa**
- ✅ **Attack Trees** para cada ameaça
- ✅ **Defense Trees** com contramedidas
- ✅ **Runbooks** para cada tipo de incidente
- ✅ **Post-Mortem Templates**
- ✅ **Relatório Template** (80% pré-preenchido)

#### 7. **Testing & Validation**
- ✅ **Automated Tests** para todas as ameaças
- ✅ **Performance Benchmarks**
- ✅ **Scalability Tests** (até 100 serviços)
- ✅ **Chaos Engineering** scenarios

---

## ⚡ Quick Start

### Pré-requisitos

```bash
# Sistema
- Ubuntu 24.04 LTS
- 16GB RAM (mínimo 8GB)
- 50GB disco livre
- CPU com 4+ cores

# Software
- Incus/LXD
- Python 3.10+
- Prometheus
- Grafana (opcional mas recomendado)
```

### Instalação Rápida (15 minutos)

```bash
# 1. Clone/Extract projeto
cd SSLE_v2.0_Enhanced

# 2. Executar setup automático
cd scripts
sudo ./setup-v2.sh

# Opções durante instalação:
# - Número de Apache servers: 2
# - Número de Nginx servers: 1
# - Instalar Grafana: y
# - Configurar alerting: y

# 3. Verificar instalação
./verify-installation.sh

# 4. Aceder dashboards
# Wazuh: https://<WAZUH_IP>
# Prometheus: http://<PROMETHEUS_IP>:9090
# Grafana: http://<GRAFANA_IP>:3000
```

### Configuração Manual (30 minutos)

Ver [docs/INSTALLATION_GUIDE.md](docs/INSTALLATION_GUIDE.md) para instruções detalhadas.

---

## 🔧 Componentes

### 1. Service Registry

**Localização**: `scripts/service_registry.py`

Sistema de registo hierárquico com:
- Auto-discovery de serviços
- Health checking automático
- Load balancing round-robin
- API REST para consultas

```python
# Exemplo de uso
from service_registry import ServiceRegistry

registry = ServiceRegistry()
registry.register(
    name="pt.coimbra.dc1.rack1.node1.web-apache-001",
    url="http://10.100.0.20",
    health_check_interval=15
)

# Descobrir serviço
service = registry.discover("web-apache")
```

### 2. Ingestion Service

**Localização**: `scripts/ingestion_service.py`

Ponto de entrada para dados:
- Validação de payloads
- Rate limiting
- Autenticação JWT
- Forwarding para storage

### 3. Storage Service

**Localização**: `scripts/storage_service.py`

Persistência de dados:
- SQLite para desenvolvimento
- PostgreSQL ready
- CRUD API completo
- Backup automático

### 4. Analytics Service

**Localização**: `scripts/analytics_service.py`

Análise de dados:
- Agregações em tempo real
- Métricas calculadas
- Deteção de anomalias
- Export para Prometheus

### 5. Monitoring Stack

**Prometheus + Grafana + Alertmanager**

Ver [monitoring/README.md](monitoring/README.md)

### 6. SIEM (Wazuh)

Configuração completa em [security/wazuh/](security/wazuh/)

---

## 🎯 Ameaças Implementadas

### Ameaça 1: Shellshock (CVE-2014-6271)

**Severidade**: CRÍTICA 🔴

**Descrição**: Exploração de vulnerabilidade no Bash via HTTP headers

**Vetor de Ataque**:
```bash
curl -A "() { :; }; /bin/cat /etc/passwd" http://target/
```

**Deteção**:
- Wazuh Rule ID: 31166 (built-in)
- Custom Rule ID: 100100 (enhanced)
- Prometheus Alert: shellshock_attempt

**Mitigação**:
1. Block IP imediatamente (firewall-drop)
2. Quarantine do container afetado
3. Alert para SOC
4. Patch automático se disponível

**PoC**: `tests/shellshock_poc.sh`

**Post-Mortem**: `docs/postmortem/shellshock_analysis.md`

---

### Ameaça 2: HTTP Flood DDoS

**Severidade**: ALTA 🟠

**Descrição**: Ataque de negação de serviço por volume HTTP

**Vetor de Ataque**:
```bash
ab -n 10000 -c 100 http://target/
```

**Deteção**:
- Wazuh Rule ID: 31101 + 100200 (custom)
- Prometheus Metric: request_rate > threshold
- Grafana Alert: sustained_high_traffic

**Mitigação**:
1. Rate limiting adaptativo (nginx/iptables)
2. Geographic blocking se aplicável
3. Auto-scaling de réplicas (se disponível)
4. CDN/Proxy activation

**PoC**: `tests/ddos_poc.sh`

**Post-Mortem**: `docs/postmortem/ddos_analysis.md`

---

### Ameaça 3: SSH Brute Force

**Severidade**: MÉDIA 🟡

**Descrição**: Tentativas repetidas de login SSH

**Vetor de Ataque**:
```bash
hydra -l root -P passwords.txt ssh://target
```

**Deteção**:
- Wazuh Rule ID: 5551, 5712 (authentication failures)
- Custom Rule ID: 100300 (brute force pattern)
- Prometheus: failed_logins_total

**Mitigação**:
1. Temp ban após 5 tentativas (fail2ban style)
2. Require MFA após suspeita
3. Alert admin
4. Geographic analysis (whois)

**PoC**: `tests/bruteforce_poc.sh`

**Post-Mortem**: `docs/postmortem/bruteforce_analysis.md`

---

## 📊 Monitorização

### Métricas Prometheus

**Disponibilidade**:
- `service_up{service_name, location}` - Status do serviço
- `service_response_time_seconds` - Latência
- `service_http_status_code` - Códigos HTTP

**Performance**:
- `container_cpu_usage_percent` - CPU por container
- `container_memory_usage_bytes` - RAM
- `request_rate` - Requests por segundo

**Segurança**:
- `shellshock_attempts_total` - Tentativas shellshock
- `ddos_requests_blocked` - Requests bloqueados
- `failed_auth_attempts` - Falhas autenticação
- `firewall_blocks_total` - IPs bloqueados

### Dashboards Grafana

Incluídos em `monitoring/grafana/dashboards/`:

1. **SSLE Overview** - Visão geral do sistema
2. **Security Events** - Timeline de eventos
3. **Service Health** - Status todos serviços
4. **Attack Analysis** - Análise de ataques
5. **Performance** - Métricas de performance

### Alertas

Configurados em `monitoring/alertmanager/`:

- 🚨 **Critical**: Shellshock, Service Down, High CPU
- ⚠️ **Warning**: High latency, Many failed logins
- ℹ️ **Info**: New service registered, Config changed

**Canais**: Email, Slack (configurável)

---

## 📚 Documentação

### Estrutura

```
docs/
├── INSTALLATION_GUIDE.md       # Setup passo-a-passo
├── ARCHITECTURE.md             # Decisões arquiteturais
├── SECURITY_GUIDE.md           # Configurações segurança
├── MONITORING_GUIDE.md         # Prometheus + Grafana
├── RUNBOOKS/                   # Procedimentos operacionais
│   ├── incident_response.md
│   ├── shellshock_runbook.md
│   ├── ddos_runbook.md
│   └── bruteforce_runbook.md
├── ATTACK_TREES/               # Análise de ameaças
│   ├── shellshock_tree.md
│   ├── ddos_tree.md
│   └── bruteforce_tree.md
└── POSTMORTEM/                 # Análises pós-incidente
    ├── shellshock_analysis.md
    ├── ddos_analysis.md
    └── bruteforce_analysis.md
```

### Relatório Template

**Pré-preenchido 80%!**

Localização: `docs/RELATORIO_TEMPLATE.md`

Secções incluídas:
1. ✅ Introdução (completa)
2. ✅ Estado da Arte (referências incluídas)
3. ✅ Arquitetura (diagramas prontos)
4. ✅ Gestão de Riscos (attack trees feitas)
5. 📝 Abordagem 3 Ameaças (estrutura pronta, falta personalizar)
6. 📝 Avaliação (templates para preencher com teus resultados)
7. ✅ Conclusões (estrutura base)

**Apenas precisas**:
- Adicionar screenshots dos teus testes
- Preencher resultados de performance
- Personalizar análise de limitações

---

## 🧪 Testes

### Executar Todos Testes

```bash
cd tests
./run_all_tests.sh
```

### Testes Individuais

```bash
# Shellshock
./shellshock_poc.sh <target_ip>

# DDoS
./ddos_poc.sh <target_ip> --requests 1000

# Brute Force
./bruteforce_poc.sh <target_ip>

# Validar deteção
./validate_detection.sh
```

### Testes de Escalabilidade

```bash
# Testar com N serviços
./scalability_test.sh --services 50

# Benchmark
./performance_benchmark.sh
```

---

## 🎓 Para o Relatório

### Checklist do que já está feito

- [x] Arquitetura SOA completa
- [x] Sistema naming hierárquico
- [x] SIEM Wazuh configurado
- [x] 3 ameaças implementadas
- [x] Active response automático
- [x] Monitorização Prometheus
- [x] Dashboards Grafana
- [x] Attack trees documentadas
- [x] Post-mortems escritos
- [x] Scripts de teste
- [x] Documentação completa

### O que falta (para tu fazeres)

- [ ] **Screenshots** dos teus dashboards
- [ ] **Resultados** dos teus testes de performance
- [ ] **Análise** das limitações específicas do teu ambiente
- [ ] **Personalização** do relatório com teu contexto
- [ ] **Demo** preparada (15-20 min)

### Estrutura Relatório

Ver `docs/RELATORIO_TEMPLATE.md` - **80% já escrito!**

---

## 🤝 Contribuições

Este é um projeto académico. Código fornecido como base para aprendizagem.

**Autor**: Claude AI Assistant (adaptado para SSLE 2025)  
**Professor**: Vitor Cunha (vitorcunha@ua.pt)  
**Universidade**: Universidade de Aveiro - DETI

---

## 📞 Suporte

### Problemas Técnicos

1. Verificar [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)
2. Executar `./scripts/diagnostic.sh`
3. Consultar logs: `./scripts/collect_logs.sh`
4. Email: vitorcunha@ua.pt

### Dúvidas Conceptuais

Ver documentação completa em `docs/` ou contactar professor.

---

## 📄 Licença

Projeto académico - Universidade de Aveiro  
Uso restrito a fins educacionais

---

## 🏆 Resultados Esperados

Com este projeto v2.0, deves conseguir:

✅ **18-20 valores** se:
- Sistema funciona perfeitamente
- 3 ameaças bem demonstradas
- Relatório bem escrito e completo
- Demo profissional

✅ **16-17 valores** se:
- Sistema funciona com pequenos problemas
- 3 ameaças funcionam mas com limitações
- Relatório bom mas com gaps
- Demo adequada

✅ **14-15 valores** se:
- Sistema funciona basicamente
- 2-3 ameaças com implementação básica
- Relatório completo mas superficial

---

## 🚀 Próximos Passos

1. **HOJE**: Executar `./scripts/setup-v2.sh`
2. **Dia 2-3**: Testar as 3 ameaças
3. **Semana 1**: Ajustar configs e métricas
4. **Semana 2**: Escrever relatório
5. **Semana 3**: Preparar demo
6. **Semana 4**: Revisões finais

**BOA SORTE! 💪🎓**

---

*Última atualização: 14 Novembro 2025*  
*Versão: 2.0.0*  
*Status: Production Ready ✅*
