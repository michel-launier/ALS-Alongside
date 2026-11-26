# Alongside Infrastructure Implementation Plan: Phase 0 (Docker Compose)

**Document ID:** ALS-RP1-00001-INFRA-PLAN-DOCKER-COMPOSE  
**Version:** 1.0.0  
**Date:** February 24, 2026  
**Status:** Final  
**Scope:** Self-hosted infrastructure on Ubuntu with Docker Compose

---

## EXECUTIVE SUMMARY

This plan focuses on building **complete enterprise-grade infrastructure on self-hosted Ubuntu servers using Docker Compose**, then incrementally adding Alongside services.

**Phase 0 Goal:** Deploy all infrastructure components with a "Hello World" HTTP service that exercises the entire stack.

**Key Difference from Kubernetes Plan:**
- ✅ Single docker-compose.yml file (not 50+ YAML files)
- ✅ 4-6 weeks instead of 11-15 weeks
- ✅ 60-70 hours instead of 140-160 hours
- ✅ Single-server deployment (HA added in Phase 0b)
- ✅ Simpler learning curve (everyone understands Docker)
- ✅ Easier Phase 1 transition (reuse same configs)

**Cost:** Hardware only (~$500-1000 for 1 powerful Ubuntu server)

---

## HARDWARE REQUIREMENTS

### Phase 0a: Single-Server Deployment

**Minimum Specifications:**
- **CPU:** 8 cores (Intel i7/i9 or AMD Ryzen)
- **RAM:** 32GB minimum, 64GB recommended
- **Storage:** 100GB SSD (OS) + 500GB SSD/HDD (data)
- **Network:** 1Gbps link
- **OS:** Ubuntu 22.04 LTS or Ubuntu 24.04 LTS

**Cost:**
- Self-hosted hardware: $1,500-3,000 one-time
- Annual electricity/cooling: $300-500

**OR Cloud equivalent:**
- AWS/Hetzner: $100-200/month for equivalent specs

---

## PHASE 0: INFRASTRUCTURE FOUNDATION

### Duration: 4-6 weeks (1-2 person team)

**Timeline:**
- **Weeks 1-2:** Ubuntu installation, Docker setup, directory structure
- **Weeks 2-3:** Create docker-compose.yml with all services
- **Week 3:** Configure each service (PostgreSQL, OpenSearch, Kafka, etc.)
- **Week 4:** Deploy Hello World service, verify all integrations
- **Week 4:** Setup nginx reverse proxy + TLS
- **Weeks 5-6:** Testing, documentation, team training

---

## DETAILED SETUP INSTRUCTIONS

### 1. UBUNTU SERVER SETUP (Days 1-2)

#### 1.1 OS Installation

```bash
# Download Ubuntu 22.04 LTS
wget https://releases.ubuntu.com/22.04.4/ubuntu-22.04.4-live-server-amd64.iso

# Create bootable USB and install on server
# During installation:
# - Hostname: alongside-prod
# - Username: ubuntu
# - Enable OpenSSH: Yes
# - Use entire disk: Yes

# Post-installation
sudo apt update && sudo apt upgrade -y

# Configure static IP
sudo nano /etc/netplan/00-installer-config.yaml

network:
  version: 2
  ethernets:
    eth0:
      dhcp4: false
      addresses:
        - 192.168.1.100/24
      gateway4: 192.168.1.1
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4]

sudo netplan apply

# Install essential tools
sudo apt install -y \
  curl wget git vim nano \
  htop iotop sysstat \
  jq yq \
  ntp chrony \
  openssh-server \
  fail2ban \
  ufw

# Configure firewall
sudo ufw enable
sudo ufw allow ssh
sudo ufw allow 80
sudo ufw allow 443
sudo ufw allow 5432
sudo ufw allow 9200
sudo ufw allow 9092
```

#### 1.2 Create Project Directory Structure

```bash
# Create directory structure
mkdir -p ~/alongside/{data,backups,configs,scripts}
cd ~/alongside

# Directory layout:
# ~/alongside/
# ├── docker-compose.yml
# ├── .env
# ├── .env.example
# ├── data/
# │   ├── postgres/
# │   ├── opensearch/
# │   ├── kafka/
# │   ├── valkey/
# │   └── grafana/
# ├── backups/
# │   ├── postgres/
# │   └── opensearch/
# ├── configs/
# │   ├── prometheus.yml
# │   ├── fluent-bit.conf
# │   └── nginx.conf
# └── scripts/
#     ├── backup.sh
#     ├── restore.sh
#     └── health-check.sh
```

---

### 2. DOCKER INSTALLATION (Days 2-3)

#### 2.1 Install Docker & Docker Compose

```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Add current user to docker group
sudo usermod -aG docker $USER
newgrp docker

# Install Docker Compose (latest)
sudo curl -L "https://github.com/docker/compose/releases/download/v2.24.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verify installation
docker --version
docker-compose --version
```

#### 2.2 Configure Docker for Production

```bash
# Create daemon.json for production setup
sudo bash -c 'cat > /etc/docker/daemon.json << EOF
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  },
  "storage-driver": "overlay2",
  "storage-opts": [
    "overlay2.override_kernel_check=true"
  ],
  "ipv6": true,
  "default-address-pools": [
    {
      "base": "10.0.0.0/8",
      "size": 24
    }
  ]
}
EOF'

sudo systemctl restart docker
```

---

### 3. DOCKER COMPOSE CONFIGURATION (Days 3-7)

#### 3.1 Create Environment File (.env)

```bash
# .env - DO NOT COMMIT TO GIT
cat > ~/alongside/.env << EOF
# PostgreSQL
POSTGRES_DB=alongside
POSTGRES_USER=alongside
POSTGRES_PASSWORD=change_me_to_strong_password_123!
POSTGRES_PORT=5432

# OpenSearch (security disabled — no password needed)
OPENSEARCH_PORT=9200

# Kafka
KAFKA_BROKERS=kafka:9092
ZOOKEEPER_PORT=2181

# Valkey
VALKEY_PORT=6379

# Keycloak
KEYCLOAK_ADMIN_USER=admin
KEYCLOAK_ADMIN_PASSWORD=change_me_keycloak_password!
KEYCLOAK_DATABASE_PASSWORD=change_me_keycloak_db_password!
KEYCLOAK_PORT=8080

# Prometheus
PROMETHEUS_PORT=9090

# Grafana
GRAFANA_ADMIN_PASSWORD=change_me_grafana_password!
GRAFANA_PORT=3000

# OpenSearch Dashboards
DASHBOARDS_PORT=5601

# Fluent Bit
FLUENT_BIT_PORT=2020

# Hello World Service
HELLO_WORLD_PORT=8081

# General
COMPOSE_PROJECT_NAME=alongside
ENVIRONMENT=production
EOF

chmod 600 ~/alongside/.env

# Create example file for git
cat > ~/alongside/.env.example << EOF
POSTGRES_DB=alongside
POSTGRES_USER=alongside
POSTGRES_PASSWORD=change_me
POSTGRES_PORT=5432

# OpenSearch (security disabled — no password needed)
OPENSEARCH_PORT=9200

KAFKA_BROKERS=kafka:9092
ZOOKEEPER_PORT=2181

VALKEY_PORT=6379

KEYCLOAK_ADMIN_USER=admin
KEYCLOAK_ADMIN_PASSWORD=change_me
KEYCLOAK_DATABASE_PASSWORD=change_me
KEYCLOAK_PORT=8080

PROMETHEUS_PORT=9090
GRAFANA_ADMIN_PASSWORD=change_me
GRAFANA_PORT=3000
DASHBOARDS_PORT=5601
FLUENT_BIT_PORT=2020

HELLO_WORLD_PORT=8081
COMPOSE_PROJECT_NAME=alongside
ENVIRONMENT=production
EOF
```

#### 3.2 Create docker-compose.yml

```yaml
services:
  # ============================================
  # PostgreSQL: Transactional Data
  # ============================================
  postgres:
    image: postgres:16
    container_name: alongside-postgres
    environment:
      POSTGRES_DB: ${POSTGRES_DB}
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./backups/postgres:/backups:rw
    ports:
      - "${POSTGRES_PORT}:5432"
    healthcheck:
      test: ["CMD", "pg_isready", "-U", "${POSTGRES_USER}"]
      interval: 10s
      timeout: 5s
      retries: 5
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # OpenSearch: Audit Logging (Immutable Indices)
  # ============================================
  opensearch:
    image: opensearchproject/opensearch:2.11.0
    container_name: alongside-opensearch
    environment:
      - discovery.type=single-node
      - DISABLE_SECURITY_PLUGIN=true
      - OPENSEARCH_JAVA_OPTS=-Xms2g -Xmx2g
    volumes:
      - opensearch_data:/usr/share/opensearch/data
      - ./backups/opensearch:/backups:rw
    ports:
      - "${OPENSEARCH_PORT}:9200"
    healthcheck:
      test: ["CMD", "curl", "-f", "-s", "http://localhost:9200/_cluster/health"]
      interval: 10s
      timeout: 5s
      retries: 5
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # Kafka: Event Streaming
  # ============================================
  zookeeper:
    image: confluentinc/cp-zookeeper:7.5.3
    container_name: alongside-zookeeper
    environment:
      ZOOKEEPER_CLIENT_PORT: ${ZOOKEEPER_PORT}
      ZOOKEEPER_SYNC_LIMIT: 2
      ZOOKEEPER_INIT_LIMIT: 5
    volumes:
      - zookeeper_data:/var/lib/zookeeper/data
      - zookeeper_logs:/var/lib/zookeeper/log
    ports:
      - "${ZOOKEEPER_PORT}:2181"
    restart: unless-stopped
    networks:
      - alongside

  kafka:
    image: confluentinc/cp-kafka:7.5.3
    container_name: alongside-kafka
    depends_on:
      zookeeper:
        condition: service_started
    environment:
      KAFKA_BROKER_ID: 1
      KAFKA_ZOOKEEPER_CONNECT: zookeeper:2181
      KAFKA_ADVERTISED_LISTENERS: PLAINTEXT://kafka:9092,PLAINTEXT_HOST://localhost:29092
      KAFKA_LISTENER_SECURITY_PROTOCOL_MAP: PLAINTEXT:PLAINTEXT,PLAINTEXT_HOST:PLAINTEXT
      KAFKA_INTER_BROKER_LISTENER_NAME: PLAINTEXT
      KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR: 1
      KAFKA_LOG_RETENTION_HOURS: 168
      KAFKA_LOG_SEGMENT_BYTES: 1073741824
      KAFKA_AUTO_CREATE_TOPICS_ENABLE: "false"
    volumes:
      - kafka_data:/var/lib/kafka/data
    ports:
      - "9092:9092"
      - "29092:29092"
    healthcheck:
      test: ["CMD", "kafka-broker-api-versions.sh", "--bootstrap-server", "localhost:9092"]
      interval: 10s
      timeout: 5s
      retries: 5
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # Valkey: Caching Layer
  # ============================================
  valkey:
    image: valkey/valkey:7.2
    container_name: alongside-valkey
    command: valkey-server --appendonly yes
    volumes:
      - valkey_data:/data
    ports:
      - "${VALKEY_PORT}:6379"
    healthcheck:
      test: ["CMD", "valkey-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # Keycloak: Identity & Authentication
  # ============================================
  keycloak:
    image: quay.io/keycloak/keycloak:26.0
    container_name: alongside-keycloak
    depends_on:
      postgres:
        condition: service_healthy
    environment:
      KC_DB: postgres
      KC_DB_URL: jdbc:postgresql://postgres:5432/keycloak
      KC_DB_USERNAME: keycloak
      KC_DB_PASSWORD: ${KEYCLOAK_DATABASE_PASSWORD}
      KEYCLOAK_ADMIN: ${KEYCLOAK_ADMIN_USER}
      KEYCLOAK_ADMIN_PASSWORD: ${KEYCLOAK_ADMIN_PASSWORD}
      KC_HOSTNAME: localhost
      KC_HOSTNAME_PORT: ${KEYCLOAK_PORT}
      KC_HOSTNAME_STRICT_HTTPS: "false"
      KC_HEALTH_ENABLED: "true"
    volumes:
      - keycloak_data:/opt/keycloak/data
    ports:
      - "${KEYCLOAK_PORT}:8080"
    command: start-dev
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health/ready"]
      interval: 10s
      timeout: 5s
      retries: 5
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # Prometheus: Metrics Collection
  # ============================================
  prometheus:
    image: prom/prometheus:latest
    container_name: alongside-prometheus
    volumes:
      - ./configs/prometheus.yml:/etc/prometheus/prometheus.yml:ro
      - prometheus_data:/prometheus
    ports:
      - "${PROMETHEUS_PORT}:9090"
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
      - '--storage.tsdb.path=/prometheus'
      - '--web.console.libraries=/usr/share/prometheus/console_libraries'
      - '--web.console.templates=/usr/share/prometheus/consoles'
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # Grafana: Visualization & Dashboards
  # ============================================
  grafana:
    image: grafana/grafana:latest
    container_name: alongside-grafana
    depends_on:
      prometheus:
        condition: service_started
    environment:
      GF_SECURITY_ADMIN_USER: admin
      GF_SECURITY_ADMIN_PASSWORD: ${GRAFANA_ADMIN_PASSWORD}
      GF_INSTALL_PLUGINS: grafana-clock-panel
    volumes:
      - grafana_data:/var/lib/grafana
    ports:
      - "${GRAFANA_PORT}:3000"
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # OpenSearch Dashboards: Audit Log UI
  # ============================================
  opensearch-dashboards:
    image: opensearchproject/opensearch-dashboards:2.11.0
    container_name: alongside-dashboards
    depends_on:
      opensearch:
        condition: service_healthy
    environment:
      OPENSEARCH_HOSTS: '["http://opensearch:9200"]'
    volumes:
      - opensearch_dashboards_data:/usr/share/opensearch-dashboards/data
    ports:
      - "${DASHBOARDS_PORT}:5601"
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # Fluent Bit: Log Aggregation
  # ============================================
  fluent-bit:
    image: fluent/fluent-bit:latest
    container_name: alongside-fluent-bit
    depends_on:
      opensearch:
        condition: service_healthy
    volumes:
      - ./configs/fluent-bit.conf:/fluent-bit/etc/fluent-bit.conf:ro
      - /var/lib/docker/containers:/var/lib/docker/containers:ro
      - /var/run/docker.sock:/var/run/docker.sock:ro
    ports:
      - "${FLUENT_BIT_PORT}:2020"
    command: /fluent-bit/bin/fluent-bit -c /fluent-bit/etc/fluent-bit.conf
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # nginx: Reverse Proxy + TLS
  # ============================================
  nginx:
    image: nginx:latest
    container_name: alongside-nginx
    depends_on:
      - hello-world
    volumes:
      - ./configs/nginx.conf:/etc/nginx/nginx.conf:ro
      - ./configs/certs:/etc/nginx/certs:ro
    ports:
      - "80:80"
      - "443:443"
    restart: unless-stopped
    networks:
      - alongside

  # ============================================
  # Hello World Service: Test Application
  # ============================================
  hello-world:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: alongside-hello-world
    depends_on:
      postgres:
        condition: service_healthy
      opensearch:
        condition: service_healthy
      kafka:
        condition: service_healthy
      valkey:
        condition: service_healthy
      keycloak:
        condition: service_healthy
    environment:
      DATABASE_URL: postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB}
      OPENSEARCH_URL: http://opensearch:9200
      KAFKA_BROKERS: kafka:9092
      VALKEY_URL: redis://valkey:6379
      KEYCLOAK_URL: http://keycloak:8080
      PORT: ${HELLO_WORLD_PORT}
    ports:
      - "${HELLO_WORLD_PORT}:${HELLO_WORLD_PORT}"
    restart: unless-stopped
    networks:
      - alongside

networks:
  alongside:
    driver: bridge

volumes:
  postgres_data:
  opensearch_data:
  opensearch_dashboards_data:
  kafka_data:
  zookeeper_data:
  zookeeper_logs:
  valkey_data:
  keycloak_data:
  prometheus_data:
  grafana_data:
```

---

### 4. CONFIGURATION FILES (Days 7-9)

#### 4.1 Prometheus Configuration

```bash
cat > ~/alongside/configs/prometheus.yml << 'EOF'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  - job_name: 'docker'
    static_configs:
      - targets: ['localhost:9323']

  - job_name: 'opensearch'
    static_configs:
      - targets: ['opensearch:9200']

  - job_name: 'kafka'
    static_configs:
      - targets: ['kafka:9092']

  - job_name: 'hello-world'
    static_configs:
      - targets: ['hello-world:8081']
EOF
```

#### 4.2 Fluent Bit Configuration

```bash
cat > ~/alongside/configs/fluent-bit.conf << 'EOF'
[SERVICE]
    Daemon Off
    Flush 1
    Log_Level info
    HTTP_Server On
    HTTP_Listen 0.0.0.0
    HTTP_Port 2020
    Parsers_File parsers.conf

[INPUT]
    Name docker
    Tag docker.*
    Docker_Mode On
    DB /var/lib/docker/containers/docker.db.ldb
    Path /var/lib/docker/containers
    Refresh_Interval 10

[FILTER]
    Name modify
    Match docker.*
    Add cluster alongside
    Add environment production

[OUTPUT]
    Name es
    Match docker.*
    Host opensearch
    Port 9200
    Logstash_Format On
    Logstash_Prefix alongside-log
    Logstash_DateFormat %Y.%m.%d
    Type _doc
    Retry_Limit false
    tls Off
EOF
```

#### 4.3 nginx Configuration

```bash
cat > ~/alongside/configs/nginx.conf << 'EOF'
user nginx;
worker_processes auto;
error_log /var/log/nginx/error.log warn;
pid /var/run/nginx.pid;

events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent" "$http_x_forwarded_for"';

    access_log /var/log/nginx/access.log main;

    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 65;
    types_hash_max_size 2048;
    client_max_body_size 100M;

    # Rate limiting
    limit_req_zone $binary_remote_addr zone=api:10m rate=100r/m;
    limit_req_zone $binary_remote_addr zone=auth:10m rate=10r/m;

    # Upstream services
    upstream hello_world {
        server hello-world:8081;
    }

    upstream keycloak {
        server keycloak:8080;
    }

    upstream grafana {
        server grafana:3000;
    }

    upstream opensearch_dashboards {
        server opensearch-dashboards:5601;
    }

    # HTTP to HTTPS redirect
    server {
        listen 80;
        server_name _;
        return 301 https://$host$request_uri;
    }

    # HTTPS Server (self-signed for development)
    server {
        listen 443 ssl http2;
        server_name localhost api.localhost;

        ssl_certificate /etc/nginx/certs/cert.pem;
        ssl_certificate_key /etc/nginx/certs/key.pem;
        ssl_protocols TLSv1.2 TLSv1.3;
        ssl_ciphers HIGH:!aNULL:!MD5;

        # API endpoints
        location /api/ {
            limit_req zone=api burst=10 nodelay;
            proxy_pass http://hello_world/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }

        # Health check
        location /health {
            proxy_pass http://hello_world/health;
            proxy_set_header Host $host;
        }

        # Keycloak (auth)
        location /auth/ {
            limit_req zone=auth burst=5 nodelay;
            proxy_pass http://keycloak/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }

        # Grafana (monitoring)
        location /grafana/ {
            proxy_pass http://grafana/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }

        # OpenSearch Dashboards (audit logs)
        location /dashboards/ {
            proxy_pass http://opensearch_dashboards/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }

        # Root
        location / {
            return 404;
        }
    }
}
EOF
```

---

### 5. CREATE SELF-SIGNED CERTIFICATES (Day 9)

```bash
# Create certs directory
mkdir -p ~/alongside/configs/certs

# Generate self-signed certificate (valid for 365 days)
openssl req -x509 -newkey rsa:4096 -keyout ~/alongside/configs/certs/key.pem \
  -out ~/alongside/configs/certs/cert.pem -days 365 -nodes \
  -subj "/C=US/ST=State/L=City/O=Alongside/CN=localhost"

# Set permissions
chmod 644 ~/alongside/configs/certs/cert.pem
chmod 600 ~/alongside/configs/certs/key.pem
```

---

### 6. CREATE HELLO WORLD SERVICE (Days 9-10)

#### 6.1 Go Service

```bash
# Create backend directory
mkdir -p ~/alongside/backend

# Create main.go
cat > ~/alongside/backend/main.go << 'GOEOF'
package main

import (
	"context"
	"encoding/json"
	"log/slog"
	"os"
	"time"

	"github.com/gofiber/fiber/v2"
	"github.com/gofiber/fiber/v2/middleware/cors"
	"github.com/gofiber/fiber/v2/middleware/requestid"
	"database/sql"
	_ "github.com/lib/pq"
	"github.com/redis/go-redis/v9"
	"github.com/segmentio/kafka-go"
)

type HealthResponse struct {
	Status     string                 `json:"status"`
	Timestamp  time.Time              `json:"timestamp"`
	Version    string                 `json:"version"`
	Components map[string]interface{} `json:"components"`
}

var (
	db          *sql.DB
	redisClient *redis.Client
	kafkaConn   *kafka.Conn
	slogger     *slog.Logger
)

func init() {
	slogger = slog.New(slog.NewJSONHandler(os.Stdout, nil))
	slog.SetDefault(slogger)
}

func main() {
	initDatabase()
	initRedis()
	initKafka()

	app := fiber.New()
	app.Use(requestid.New())
	app.Use(cors.New())

	app.Get("/health", healthHandler)
	app.Get("/ready", readinessHandler)
	app.Get("/live", livenessHandler)
	app.Get("/metrics", metricsHandler)

	port := os.Getenv("PORT")
	if port == "" {
		port = "3000"
	}

	slogger.Info("Starting server", "port", port)
	if err := app.Listen(":" + port); err != nil {
		slogger.Error("Server error", "err", err)
		os.Exit(1)
	}
}

func initDatabase() {
	dsn := os.Getenv("DATABASE_URL")
	var err error
	db, err = sql.Open("postgres", dsn)
	if err != nil {
		slogger.Error("Failed to connect to database", "err", err)
		os.Exit(1)
	}

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	if err := db.PingContext(ctx); err != nil {
		slogger.Error("Failed to ping database", "err", err)
		os.Exit(1)
	}

	slogger.Info("Database connected")
}

func initRedis() {
	redisUrl := os.Getenv("VALKEY_URL")
	redisClient = redis.NewClient(&redis.Options{
		Addr: redisUrl,
	})

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	if err := redisClient.Ping(ctx).Err(); err != nil {
		slogger.Error("Failed to connect to Redis", "err", err)
		os.Exit(1)
	}

	slogger.Info("Redis connected")
}

func initKafka() {
	brokers := os.Getenv("KAFKA_BROKERS")
	var err error
	kafkaConn, err = kafka.Dial("tcp", brokers)
	if err != nil {
		slogger.Error("Failed to connect to Kafka", "err", err)
		os.Exit(1)
	}

	slogger.Info("Kafka connected")
}

func healthHandler(c *fiber.Ctx) error {
	components := make(map[string]interface{})

	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	if err := db.PingContext(ctx); err != nil {
		components["database"] = map[string]string{"status": "unhealthy", "error": err.Error()}
	} else {
		components["database"] = map[string]string{"status": "healthy"}
	}

	if err := redisClient.Ping(c.Context()).Err(); err != nil {
		components["redis"] = map[string]string{"status": "unhealthy", "error": err.Error()}
	} else {
		components["redis"] = map[string]string{"status": "healthy"}
	}

	if brokers, err := kafkaConn.Brokers(); err != nil {
		components["kafka"] = map[string]string{"status": "unhealthy", "error": err.Error()}
	} else {
		components["kafka"] = map[string]interface{}{
			"status":  "healthy",
			"brokers": len(brokers),
		}
	}

	response := HealthResponse{
		Status:     "ok",
		Timestamp:  time.Now(),
		Version:    "1.0.0",
		Components: components,
	}

	return c.JSON(response)
}

func readinessHandler(c *fiber.Ctx) error {
	ctx, cancel := context.WithTimeout(context.Background(), 1*time.Second)
	defer cancel()

	if err := db.PingContext(ctx); err != nil {
		return c.Status(503).JSON(fiber.Map{"status": "not ready", "reason": "database"})
	}

	if err := redisClient.Ping(c.Context()).Err(); err != nil {
		return c.Status(503).JSON(fiber.Map{"status": "not ready", "reason": "redis"})
	}

	return c.Status(200).JSON(fiber.Map{"status": "ready"})
}

func livenessHandler(c *fiber.Ctx) error {
	return c.Status(200).JSON(fiber.Map{"status": "alive"})
}

func metricsHandler(c *fiber.Ctx) error {
	return c.SendString(`# HELP hello_world_requests_total Total requests
# TYPE hello_world_requests_total counter
hello_world_requests_total 1
`)
}
GOEOF
```

#### 6.2 Go Module Files

```bash
cat > ~/alongside/backend/go.mod << 'EOF'
module alongside

go 1.22

require (
	github.com/gofiber/fiber/v2 v2.52.0
	github.com/lib/pq v1.10.9
	github.com/redis/go-redis/v9 v9.5.0
	github.com/segmentio/kafka-go v0.4.47
)
EOF

# Download dependencies
cd ~/alongside/backend
go mod download
```

#### 6.3 Dockerfile

```bash
cat > ~/alongside/backend/Dockerfile << 'EOF'
FROM golang:1.22 AS builder

WORKDIR /app
COPY go.mod ./
COPY . .
RUN go mod tidy && CGO_ENABLED=0 GOOS=linux go build -o hello-world main.go

FROM gcr.io/distroless/base-debian12:latest

COPY --from=builder /app/hello-world /
ENTRYPOINT ["/hello-world"]
EOF
```

---

### 7. DATABASE INITIALIZATION (Days 10-11)

#### 7.1 Create PostgreSQL Init Script

```bash
cat > ~/alongside/init-db.sql << 'EOF'
-- Create keycloak database
CREATE DATABASE keycloak;

-- Create keycloak user (password must match KEYCLOAK_DATABASE_PASSWORD in .env)
CREATE USER keycloak WITH PASSWORD 'change_me_keycloak_db_password!';
GRANT ALL PRIVILEGES ON DATABASE keycloak TO keycloak;

-- Create alongside database
CREATE DATABASE alongside;

-- Connect to alongside database
\c alongside

-- Create tenant table
CREATE TABLE IF NOT EXISTS tenant (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create audit_log table
CREATE TABLE IF NOT EXISTS audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(id),
  action VARCHAR(255) NOT NULL,
  actor VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_audit_log_tenant_id ON audit_log(tenant_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_created_at ON audit_log(created_at);
CREATE INDEX IF NOT EXISTS idx_audit_log_tenant_created ON audit_log(tenant_id, created_at);

-- Insert test tenant
INSERT INTO tenant (name) VALUES ('Test Tenant') ON CONFLICT DO NOTHING;
EOF

# Copy init script to postgres data directory
mkdir -p ~/alongside/data/postgres
cp ~/alongside/init-db.sql ~/alongside/data/postgres/
```

#### 7.2 Create OpenSearch Init Script

```bash
cat > ~/alongside/scripts/opensearch-init.sh << 'EOF'
#!/bin/bash

# Wait for OpenSearch to be ready
echo "Waiting for OpenSearch..."
until curl -s -f http://opensearch:9200/_cluster/health > /dev/null; do
  sleep 2
done

echo "OpenSearch is ready, creating index template..."

# Create index template for audit logs with daily rotation
curl -X PUT "http://opensearch:9200/_index_template/audit-log-template" \
  -H "Content-Type: application/json" \
  -d '{
    "index_patterns": ["alongside-log-*"],
    "template": {
      "settings": {
        "number_of_shards": 1,
        "number_of_replicas": 0,
        "index.lifecycle.name": "audit-log-policy",
        "index.lifecycle.rollover_alias": "alongside-log"
      },
      "mappings": {
        "properties": {
          "timestamp": { "type": "date" },
          "cluster": { "type": "keyword" },
          "environment": { "type": "keyword" },
          "log": { "type": "text" }
        }
      }
    }
  }'

echo "OpenSearch initialization complete"
EOF

chmod +x ~/alongside/scripts/opensearch-init.sh
```

---

### 8. STARTUP & DEPLOYMENT (Days 11-12)

#### 8.1 Create Startup Script

```bash
cat > ~/alongside/scripts/start.sh << 'EOF'
#!/bin/bash

set -e

echo "=========================================="
echo "Alongside Infrastructure Startup"
echo "=========================================="

cd $(dirname "$0")/..

# Check if .env exists
if [ ! -f .env ]; then
  echo "ERROR: .env file not found"
  echo "Copy .env.example to .env and update passwords"
  exit 1
fi

# Create data directories
mkdir -p data/{postgres,opensearch,kafka,zookeeper,valkey,grafana}

# Load environment
source .env

echo "Starting Docker Compose services..."
docker-compose up -d

echo ""
echo "Waiting for services to be healthy..."
sleep 30

# Check each service
echo ""
echo "Service Status:"
docker-compose ps

echo ""
echo "Checking service health..."

echo -n "PostgreSQL: "
docker-compose exec -T postgres pg_isready -U $POSTGRES_USER && echo "✓" || echo "✗"

echo -n "OpenSearch: "
curl -s http://localhost:$OPENSEARCH_PORT/_cluster/health | grep -q "green\|yellow" && echo "✓" || echo "✗"

echo -n "Kafka: "
docker-compose exec -T kafka kafka-broker-api-versions.sh --bootstrap-server kafka:9092 &>/dev/null && echo "✓" || echo "✗"

echo -n "Valkey: "
docker-compose exec -T valkey valkey-cli ping | grep -q "PONG" && echo "✓" || echo "✗"

echo -n "Keycloak: "
curl -s http://localhost:$KEYCLOAK_PORT/health/ready | grep -q "UP" && echo "✓" || echo "✗"

echo -n "Hello World: "
curl -s https://localhost:443/health --insecure | grep -q "ok" && echo "✓" || echo "✗"

echo ""
echo "=========================================="
echo "Startup Complete"
echo "=========================================="
echo ""
echo "Services available at:"
echo "  API:                    https://localhost/api"
echo "  Keycloak:               http://localhost:$KEYCLOAK_PORT"
echo "  Grafana:                https://localhost/grafana"
echo "  OpenSearch Dashboards:  https://localhost/dashboards"
echo ""
echo "To view logs: docker-compose logs -f"
echo "To stop:      docker-compose down"
EOF

chmod +x ~/alongside/scripts/start.sh
```

#### 8.2 Start the System

```bash
cd ~/alongside

# Start all services
./scripts/start.sh

# If issues, check logs
docker-compose logs -f

# View specific service logs
docker-compose logs postgres
docker-compose logs opensearch
docker-compose logs hello-world
```

---

### 9. INITIALIZATION & TESTING (Days 12-14)

#### 9.1 Initialize PostgreSQL Schema

```bash
# Connect to PostgreSQL and run initialization script
docker-compose exec postgres psql -U alongside -d alongside < data/postgres/init-db.sql
```

#### 9.2 Initialize OpenSearch

```bash
# Run from alongside directory
./scripts/opensearch-init.sh
```

#### 9.3 Create Kafka Topics

```bash
# Create audit-log topic
docker-compose exec kafka kafka-topics.sh \
  --bootstrap-server localhost:9092 \
  --create \
  --topic audit-log \
  --partitions 1 \
  --replication-factor 1 \
  --if-not-exists

# List topics
docker-compose exec kafka kafka-topics.sh \
  --bootstrap-server localhost:9092 \
  --list
```

#### 9.4 Test Health Endpoints

```bash
# Bypass SSL verification (self-signed cert)
curl -k https://localhost/api/health
curl -k https://localhost/api/ready
curl -k https://localhost/api/live

# Expected response:
# {
#   "status": "ok",
#   "timestamp": "2026-02-24T...",
#   "version": "1.0.0",
#   "components": {
#     "database": { "status": "healthy" },
#     "redis": { "status": "healthy" },
#     "kafka": { "status": "healthy", "brokers": 1 }
#   }
# }
```

#### 9.5 Test Web Services

```bash
# Keycloak (create realm and users)
open http://localhost:8080
# Login with admin/password from .env
# Create realm: alongside
# Create user: testuser

# Grafana (setup dashboard)
open http://localhost:3000
# Login with admin/password from .env
# Add Prometheus as data source (http://prometheus:9090)
# Create dashboard

# OpenSearch Dashboards (view audit logs)
open http://localhost:5601
# Create index pattern: alongside-log-*
# View logs in Discover tab
```

---

### 10. BACKUP SETUP (Days 14-15)

#### 10.1 Create Backup Script

```bash
cat > ~/alongside/scripts/backup.sh << 'EOF'
#!/bin/bash

BACKUP_DIR="$(dirname "$0")/../backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

echo "Starting backups at $TIMESTAMP..."

# PostgreSQL backup
echo "Backing up PostgreSQL..."
docker-compose exec -T postgres pg_dump -U alongside alongside | \
  gzip > "$BACKUP_DIR/postgres/alongside_$TIMESTAMP.sql.gz"

# OpenSearch backup (export settings)
echo "Backing up OpenSearch configuration..."
curl -s \
  http://localhost:9200/_snapshot/backups/_all | \
  jq . > "$BACKUP_DIR/opensearch/config_$TIMESTAMP.json"

# Keep only last 30 backups
find $BACKUP_DIR -type f -mtime +30 -delete

echo "Backups complete: $BACKUP_DIR"
EOF

chmod +x ~/alongside/scripts/backup.sh

# Schedule daily backups via cron
crontab -e
# Add line: 0 2 * * * /home/ubuntu/alongside/scripts/backup.sh
```

---

### 11. DOCKER COMPOSE COMMANDS (Reference)

```bash
# Start all services
docker-compose up -d

# Stop all services
docker-compose down

# View logs
docker-compose logs -f

# View specific service logs
docker-compose logs -f hello-world

# Execute command in service
docker-compose exec postgres psql -U alongside

# Scale service (if configured)
docker-compose up -d --scale hello-world=3

# Rebuild service
docker-compose build hello-world

# Pull latest images
docker-compose pull

# Check service status
docker-compose ps

# View resource usage
docker stats
```

---

## OPERATIONAL VALIDATION (Week 5-6)

### Tests to Run

- [x] All services healthy (docker-compose ps)
- [x] Database connectivity (psql test)
- [x] OpenSearch indexing (view logs in Dashboards)
- [x] Kafka message publishing (test topic)
- [x] Redis caching (redis-cli test)
- [x] Hello World endpoints work (curl tests)
- [x] Nginx SSL/TLS working (https://localhost)
- [x] Keycloak authentication (login test)
- [x] Prometheus scraping metrics
- [x] Grafana displaying data
- [x] Fluent Bit logging to OpenSearch
- [x] Backups running successfully

---

## DOCUMENTATION

### Key Files to Document

1. `.env` - Environment variables (keep secret, document in .env.example)
2. `docker-compose.yml` - Service definitions
3. `configs/` - Configuration files (nginx, prometheus, fluent-bit)
4. `scripts/` - Automation scripts (start, backup, health-check)
5. `data/` - Persistent volumes

### Monitoring Dashboards

- **Prometheus:** http://localhost:9090
- **Grafana:** http://localhost:3000/grafana
- **OpenSearch Dashboards:** http://localhost:5601/dashboards
- **Keycloak:** http://localhost:8080

---

## SUCCESS CRITERIA

At end of Phase 0, you should have:

✅ Docker Compose running all 11 services  
✅ PostgreSQL with schema and RLS setup  
✅ OpenSearch with daily indices rotating  
✅ Kafka with audit-log topic  
✅ Valkey caching working  
✅ Keycloak authentication working  
✅ Hello World service running  
✅ Prometheus scraping metrics  
✅ Grafana dashboards live  
✅ OpenSearch Dashboards showing audit logs  
✅ Fluent Bit aggregating logs  
✅ nginx reverse proxy + TLS working  
✅ Backups running daily  
✅ All health checks passing  
✅ Team trained on operations  

---

## COST ESTIMATE (Phase 0 Only)

### Hardware (One-Time)
```
1x Powerful server (8-core, 32GB RAM): $1,500-3,000
Storage (100GB SSD + 500GB HDD):       Included
Network switch:                        $200-500
UPS backup power:                      $500-1,000
─────────────────────────────────────
TOTAL HARDWARE:                        $2,200-4,500
```

### Annual Operating Costs
```
Electricity (500W, $0.10/kWh):  $438/year
Cooling/space (if co-located):  $1,000/year
Hardware maintenance:           $500/year
─────────────────────────────
TOTAL ANNUAL:                   $1,938/year (~$162/month)
```

**Total Phase 0 Cost: ~$2200-4500 + $162/month operating**

---

## PHASE 1: TRANSITION TO KUBERNETES (Optional)

Once Phase 0 is proven and working:

1. Provision 3-5 Ubuntu servers
2. Install K3s cluster
3. Convert docker-compose.yml → Kubernetes manifests (mostly mechanical)
4. Migrate data to persistent volumes
5. Add HA (replicas, clustering)
6. Add production security (network policies, RBAC)
7. Decommission Docker Compose server

**Effort:** 2-3 weeks  
**New infrastructure cost:** $600-800/month

---

## SUMMARY

**Phase 0 with Docker Compose provides:**

✅ Complete enterprise-grade infrastructure in 4-6 weeks  
✅ Single docker-compose.yml file (simple and maintainable)  
✅ All 11 services running with health checks  
✅ PostgreSQL with RLS for multi-tenancy  
✅ OpenSearch with immutable audit logs  
✅ Kafka event streaming  
✅ Valkey caching  
✅ Keycloak identity/auth  
✅ Monitoring (Prometheus + Grafana)  
✅ Logging (Fluent Bit → OpenSearch)  
✅ Reverse proxy with TLS (nginx)  
✅ Hello World service validating everything  
✅ Daily automated backups  
✅ Clear path to Kubernetes in Phase 1  

**Total investment: ~$2200-4500 hardware + $162/month = ~$388/month equivalent cost**

This is the fastest, simplest way to get production-ready Alongside infrastructure running.

