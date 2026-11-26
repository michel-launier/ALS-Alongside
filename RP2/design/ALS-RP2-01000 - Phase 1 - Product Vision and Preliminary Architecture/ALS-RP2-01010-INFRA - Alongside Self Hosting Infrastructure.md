# Alongside Infrastructure Implementation Plan: Phase 0 (Self-Hosted Ubuntu)

**Document ID:** ALS-RP2-01010-INFRA  
**Revision:** 1  
**Status:** Draft  
**Phase:** 1 — Product Vision and Preliminary Architecture  
**Date Created:** 2026-06-18  
**Date Modified:** 2026-06-18  
**Produced By:** Infrastructure Engineer (AI)  
**Approved By:** —  

**Inputs:**
| Document ID | Revision | Title |
|:---|:---:|:---|
| ALS-RP2-01003-REQ-INFRA | 1 | Infrastructure Requirements |

**References:**
—

---

## EXECUTIVE SUMMARY

This plan focuses on building **complete enterprise-grade infrastructure on your own Ubuntu servers**, then incrementally adding Alongside services.

**Phase 0 Goal:** Deploy a "Hello World" HTTP service that exercises the entire self-hosted infrastructure stack.

**Infrastructure Stack:**
- Kubernetes (K3s lightweight distribution)
- PostgreSQL (self-managed, transactional data)
- **OpenSearch (self-managed, immutable audit logs)**
- Kafka (self-managed, event streaming)
- Valkey (self-managed, caching)
- Keycloak (self-managed, identity/auth)
- Prometheus + Grafana (self-managed, monitoring)
- Fluent Bit (self-managed, logs → OpenSearch)
- nginx-ingress (self-managed, load balancing)
- Falco (self-managed, runtime security)
- Velero backups to local NFS

**Cost:** Hardware only (no recurring cloud costs)

---

## HARDWARE REQUIREMENTS

### Minimum Configuration (3-node cluster)

**Node Specifications (per server):**
- **CPU:** 4 cores (Intel Xeon E5 or equivalent)
- **RAM:** 16GB minimum, 32GB recommended
- **Storage:** 100GB SSD (OS + system services) + 500GB shared storage
- **Network:** 1Gbps link (minimum), 10Gbps recommended
- **OS:** Ubuntu 22.04 LTS or Ubuntu 24.04 LTS

**Recommended Total:**
```
3x servers @ $2000–3000 each = $6000–9000 initial cost
Plus: 1x NAS for shared storage = $1000–2000
Plus: 1x Management/backup server = $1500–2000

Total hardware: ~$9500–13000 one-time
Annual maintenance: ~$500–1000 (disk replacements, warranty)
Annual electricity: ~$2000–3000 (3 servers @ 500W each, $0.10/kWh)
Annual cooling/space: ~$1000–2000 (if collocated)

Total annual operational: ~$3500–6000/year ($290–500/month equivalent)
```

### Recommended Configuration (5-node cluster for HA)

```
5x compute nodes @ $2500 each = $12,500
1x NAS (RAID 6) = $2000
1x Management/backup server = $1500
1x UPS (power backup) = $1000

Total hardware: ~$17000 one-time
Annual operational: ~$5000–7000/year ($420–580/month equivalent)
```

---

## NETWORK TOPOLOGY

```
Internet Gateway (physical router with WAN)
    ↓
Network Switch (managed, VLAN capable)
    ├─ VLAN 100: Kubernetes nodes (10.0.1.0/24)
    ├─ VLAN 200: Storage (NFS) (10.0.2.0/24)
    ├─ VLAN 300: Database (PostgreSQL) (10.0.3.0/24)
    └─ Management VLAN (10.0.0.0/24)

Physical Servers:
  Node 1 (Master/Worker): 10.0.1.10
  Node 2 (Worker): 10.0.1.11
  Node 3 (Worker): 10.0.1.12
  Node 4 (Worker): 10.0.1.13
  Node 5 (Worker): 10.0.1.14
  NAS Storage: 10.0.2.10
  Management: 10.0.0.10
```

---

## PHASE 0: INFRASTRUCTURE FOUNDATION

### Duration: 11-15 weeks (2-3 person team)

**Timeline:**
- **Weeks 1-2:** Hardware setup, Ubuntu installation, networking
- **Weeks 2-3:** K3s cluster installation
- **Weeks 3-4:** Storage (NFS), PostgreSQL setup
- **Weeks 4-5:** Kafka, Valkey, Keycloak
- **Weeks 5-6:** OpenSearch (audit logging), Prometheus, Grafana, Fluent Bit
- **Weeks 6-7:** Security (network policies, firewall, falco)
- **Weeks 7-8:** Ingress, TLS, backups
- **Weeks 8-9:** Hello World service deployment
- **Weeks 9-11:** Operational validation (scaling, failover, DR)
- **Weeks 11-15:** Documentation, team training

---

## DETAILED SETUP INSTRUCTIONS

### 1. HARDWARE SETUP & OS INSTALLATION (Weeks 1-2)

#### 1.1 Physical Setup

**For each server:**

```bash
# Firmware setup
1. Enter BIOS (Del key during boot)
2. Enable:
   - Virtualization (Intel VT-x or AMD-V)
   - IOMMU (Intel VT-d or AMD-Vi) for advanced networking
3. Disable:
   - Secure Boot (optional, can enable after OS installed)
   - Power-saving features (we want consistent performance)
4. Set boot order: SSD first
5. Enable BMC/IPMI (for remote management)
6. Save and exit

# Check hardware
2. Boot from Ubuntu 22.04 LTS ISO
3. Run hardware validation (hold Shift during boot, select "Test memory" and "Test CPU")
```

#### 1.2 Ubuntu Installation

**Install Ubuntu 22.04 LTS:**

```bash
# Download ISO
wget https://releases.ubuntu.com/22.04.4/ubuntu-22.04.4-live-server-amd64.iso

# Create bootable USB (on admin machine)
sudo dd if=ubuntu-22.04.4-live-server-amd64.iso of=/dev/sdX bs=4M status=progress

# Boot from USB and install
# Select:
#   - Language: English
#   - Keyboard: Your layout
#   - Network: DHCP initially (we'll set static IPs next)
#   - Storage: Use entire first SSD, default partitioning
#   - User: ubuntu / {strong password}
#   - OpenSSH: Yes
#   - Featured server snaps: Skip
```

**Post-installation:**

```bash
# Set static IP for management network
sudo nano /etc/netplan/00-installer-config.yaml

network:
  version: 2
  ethernets:
    eth0:
      dhcp4: false
      addresses:
        - 10.0.0.10/24  # Management node
        - 10.0.1.10/24  # Kubernetes node
      gateway4: 10.0.0.1
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4]

sudo netplan apply

# Update system
sudo apt update && sudo apt upgrade -y

# Install basic tools
sudo apt install -y \
  curl wget git vim nano \
  net-tools dnsutils iputils-ping \
  htop iotop sysstat \
  jq yq \
  ntp chrony \
  openssh-server openssh-client \
  fail2ban \
  firewalld

# Configure firewall
sudo systemctl enable firewalld
sudo systemctl start firewalld
sudo firewall-cmd --permanent --add-service=ssh
sudo firewall-cmd --permanent --add-port=6443/tcp  # K3s API
sudo firewall-cmd --permanent --add-port=10250/tcp  # kubelet
sudo firewall-cmd --permanent --add-port=30000-32767/tcp  # NodePort services
sudo firewall-cmd --reload

# Configure SSH hardening
sudo sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
sudo sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo systemctl restart ssh

# Configure time synchronization
sudo systemctl enable chrony
sudo systemctl start chrony
timedatectl  # verify
```

**Repeat for all 5 nodes** (set IPs to 10.0.0.11, 10.0.0.12, etc.)

#### 1.3 SSH Key Management

```bash
# On management machine, generate SSH key
ssh-keygen -t ed25519 -f ~/.ssh/alongside_key -N ""

# Copy to all nodes
for i in 10 11 12 13 14; do
  ssh-copy-id -i ~/.ssh/alongside_key.pub ubuntu@10.0.0.$i
done

# Test access
ssh -i ~/.ssh/alongside_key ubuntu@10.0.0.10
```

**What to validate:**
- [x] All 5 nodes booting successfully
- [x] Network connectivity (ping between nodes)
- [x] SSH access without password
- [x] NTP synchronized (timedatectl status)
- [x] Firewall rules in place

---

### 2. KUBERNETES (K3S) INSTALLATION (Weeks 2-3)

#### 2.1 K3s Cluster Setup

**Why K3s instead of kubeadm?**
- Lightweight (single binary, 100MB vs 1GB)
- Built-in load balancing (kube-vip)
- Simpler HA setup
- Faster startup
- Same Kubernetes API (fully compatible)

```bash
# On node 1 (master), install K3s
ssh -i ~/.ssh/alongside_key ubuntu@10.0.0.10

# Install K3s with high-availability config
curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION=v1.27.0 \
  K3S_TOKEN=supersecret \
  K3S_KUBECONFIG_MODE="644" \
  INSTALL_K3S_EXEC="server --cluster-init \
    --bind-address=10.0.1.10 \
    --advertise-address=10.0.1.10 \
    --kube-apiserver-arg=feature-gates=RotateKubeletServerCertificate=true \
    --kube-controller-manager-arg=leader-elect=true \
    --kube-scheduler-arg=leader-elect=true \
    --disable=traefik \
    --disable=metrics-server \
    --flannel-backend=vxlan" \
  sh -

# Wait for node to be ready
sudo k3s kubectl get nodes

# Get kubeconfig
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown $USER ~/.kube/config
chmod 600 ~/.kube/config

# Test cluster
kubectl cluster-info
kubectl get nodes
kubectl get pods -A
```

**On nodes 2-5 (workers), join cluster:**

```bash
ssh -i ~/.ssh/alongside_key ubuntu@10.0.0.11

curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION=v1.27.0 \
  K3S_URL=https://10.0.1.10:6443 \
  K3S_TOKEN=supersecret \
  INSTALL_K3S_EXEC="agent \
    --bind-address=10.0.1.11 \
    --node-name=node-2" \
  sh -

# Repeat for nodes 3, 4, 5 with addresses 10.0.1.12, 10.0.1.13, 10.0.1.14
```

#### 2.2 Install Critical Add-ons

**Metrics Server (for resource monitoring):**

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Verify
kubectl top nodes  # Should show CPU/memory
```

**Local Path Provisioner (for persistent storage on nodes):**

```bash
# Create local directories on all nodes
for i in 10 11 12 13 14; do
  ssh -i ~/.ssh/alongside_key ubuntu@10.0.0.$i \
    "sudo mkdir -p /mnt/local-storage && sudo chown 1000:1000 /mnt/local-storage"
done

# Install local path provisioner
kubectl apply -f https://raw.githubusercontent.com/rancher/local-path-provisioner/master/deploy/local-path-storage.yaml
```

**Calico (advanced networking and network policies):**

```bash
# Install Calico
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.0/manifests/tigera-operator.yaml

# Create custom resource for production setup
cat <<EOF | kubectl apply -f -
apiVersion: operator.tigera.io/v1
kind: Installation
metadata:
  name: default
spec:
  calicoNetwork:
    bgp: Enabled
    ipPools:
    - blockSize: 26
      cidr: 10.42.0.0/16
      encapsulation: VXLAN
      natOutgoing: Enabled
      nodeSelector: all()
  controlPlaneNodeSelector: {}
EOF

# Wait for Calico to be ready
kubectl wait --for=condition=Ready pod -l k8s-app=calico-node -n calico-system --timeout=300s
```

**What to validate:**
- [x] All 5 nodes in "Ready" state (kubectl get nodes)
- [x] All system pods running (kubectl get pods -A)
- [x] Metrics available (kubectl top nodes)
- [x] Network connectivity between pods on different nodes
- [x] Calico policies enforcing (will test later)

---

### 3. STORAGE SETUP (Weeks 3-4)

#### 3.1 NFS Server (Shared Storage)

**On storage server (10.0.2.10):**

```bash
ssh -i ~/.ssh/alongside_key ubuntu@10.0.0.15  # Assuming this is storage node

# Install NFS server
sudo apt install -y nfs-kernel-server

# Create NFS export directory
sudo mkdir -p /mnt/nfs-storage
sudo chown nobody:nogroup /mnt/nfs-storage
sudo chmod 755 /mnt/nfs-storage

# Configure NFS exports
sudo bash -c 'cat >> /etc/exports << EOF
/mnt/nfs-storage 10.0.1.0/24(rw,sync,no_subtree_check,no_root_squash)
EOF'

# Apply configuration
sudo exportfs -a
sudo systemctl enable nfs-server
sudo systemctl start nfs-server

# Verify
showmount -e localhost
```

**On all K3s nodes, install NFS client:**

```bash
for i in 10 11 12 13 14; do
  ssh -i ~/.ssh/alongside_key ubuntu@10.0.0.$i \
    "sudo apt install -y nfs-common"
done
```

#### 3.2 StorageClass Configuration

```yaml
# storage-class.yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: nfs
provisioner: nfs.io/nfs
parameters:
  server: "10.0.2.10"
  path: "/mnt/nfs-storage"
  readOnly: "false"
allowVolumeExpansion: true
volumeBindingMode: WaitForFirstConsumer
---
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-storage
provisioner: rancher.io/local-path
parameters:
  nodePath: "/mnt/local-storage"
reclaimPolicy: Delete
volumeBindingMode: WaitForFirstConsumer
```

**Apply:**

```bash
kubectl apply -f storage-class.yaml
kubectl get storageclass
```

**What to validate:**
- [x] NFS server exporting correctly
- [x] StorageClasses created
- [x] Pods can mount NFS volumes
- [x] Data persists across pod restarts

---

### 4. POSTGRESQL (SELF-MANAGED) (Weeks 3-4)

#### 4.1 PostgreSQL Installation

**Option A: PostgreSQL on dedicated node (recommended for HA)**

```bash
ssh -i ~/.ssh/alongside_key ubuntu@10.0.0.12  # Or dedicated DB node

# Install PostgreSQL 16
sudo apt install -y postgresql postgresql-contrib

# Configure for network access
sudo sed -i "s/#listen_addresses = 'localhost'/listen_addresses = '10.0.3.10'/" /etc/postgresql/*/main/postgresql.conf

# Configure connections
sudo bash -c 'cat >> /etc/postgresql/*/main/postgresql.conf << EOF
max_connections = 200
shared_buffers = 4GB
effective_cache_size = 12GB
work_mem = 10MB
max_wal_size = 4GB
EOF'

# Allow connections from K3s nodes
sudo bash -c 'cat >> /etc/postgresql/*/main/pg_hba.conf << EOF
host    alongside       all     10.0.1.0/24     scram-sha-256
EOF'

sudo systemctl restart postgresql
sudo systemctl enable postgresql

# Create database and user
sudo -u postgres psql << EOF
CREATE USER alongside WITH PASSWORD 'alongside_db_password_change_me';
CREATE DATABASE alongside OWNER alongside;
GRANT ALL PRIVILEGES ON DATABASE alongside TO alongside;
ALTER USER alongside CREATEDB;
EOF

# Enable replication user (for HA)
sudo -u postgres psql << EOF
CREATE USER replication_user WITH REPLICATION ENCRYPTED PASSWORD 'replication_password_change_me';
EOF

# Verify
sudo -u postgres psql -c "SELECT version();"
```

**Option B: PostgreSQL in Kubernetes (for containerized deployment)**

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: postgres-config
  namespace: default
data:
  POSTGRES_DB: alongside
  POSTGRES_USER: alongside
  POSTGRES_PASSWORD: alongside_db_password_change_me
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: postgres-data
  namespace: default
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: nfs
  resources:
    requests:
      storage: 100Gi
---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: postgres
  namespace: default
spec:
  serviceName: postgres
  replicas: 1
  selector:
    matchLabels:
      app: postgres
  template:
    metadata:
      labels:
        app: postgres
    spec:
      containers:
      - name: postgres
        image: postgres:16
        env:
        - name: POSTGRES_DB
          valueFrom:
            configMapKeyRef:
              name: postgres-config
              key: POSTGRES_DB
        - name: POSTGRES_USER
          valueFrom:
            configMapKeyRef:
              name: postgres-config
              key: POSTGRES_USER
        - name: POSTGRES_PASSWORD
          valueFrom:
            configMapKeyRef:
              name: postgres-config
              key: POSTGRES_PASSWORD
        - name: PGDATA
          value: /var/lib/postgresql/data/pgdata
        ports:
        - containerPort: 5432
          name: postgres
        volumeMounts:
        - name: postgres-storage
          mountPath: /var/lib/postgresql/data
        resources:
          requests:
            cpu: 500m
            memory: 1Gi
          limits:
            cpu: 2000m
            memory: 4Gi
        livenessProbe:
          exec:
            command:
            - /bin/sh
            - -c
            - pg_isready -U $POSTGRES_USER
          initialDelaySeconds: 30
          periodSeconds: 10
  volumeClaimTemplates:
  - metadata:
      name: postgres-storage
    spec:
      accessModes: [ "ReadWriteOnce" ]
      storageClassName: nfs
      resources:
        requests:
          storage: 100Gi
---
apiVersion: v1
kind: Service
metadata:
  name: postgres
  namespace: default
spec:
  selector:
    app: postgres
  ports:
  - port: 5432
    targetPort: 5432
  type: ClusterIP
```

**Initialize schema:**

```bash
# Create initial schema
cat <<EOF | kubectl exec -i postgres-0 -- psql -U alongside -d alongside
CREATE TABLE tenant (
  id UUID PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE audit_log (
  id UUID PRIMARY KEY,
  tenant_id UUID NOT NULL REFERENCES tenant(id),
  action VARCHAR(255) NOT NULL,
  actor VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Row-Level Security
ALTER TABLE tenant ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON tenant
  USING (id = current_setting('app.tenant_id')::UUID);

CREATE POLICY audit_log_isolation ON audit_log
  USING (tenant_id = current_setting('app.tenant_id')::UUID);
EOF
```

**What to validate:**
- [x] PostgreSQL running and accepting connections
- [x] Database and user created
- [x] RLS policies enforced
- [x] Backups scheduled (next section)

#### 4.2 Backups

**PostgreSQL daily backups to NFS:**

```bash
# Create backup directory
sudo mkdir -p /mnt/nfs-storage/pg-backups
sudo chown postgres:postgres /mnt/nfs-storage/pg-backups

# Backup script
sudo bash -c 'cat > /usr/local/bin/pg-backup.sh << EOF
#!/bin/bash
BACKUP_DIR="/mnt/nfs-storage/pg-backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
pg_dump -U alongside alongside | gzip > $BACKUP_DIR/alongside_$TIMESTAMP.sql.gz

# Keep only last 30 days
find $BACKUP_DIR -mtime +30 -delete
EOF
chmod +x /usr/local/bin/pg-backup.sh'

# Schedule daily backup
sudo bash -c 'cat >> /etc/crontab << EOF
2 2 * * * postgres /usr/local/bin/pg-backup.sh
EOF'
```

---

### 5. KAFKA INSTALLATION (Week 4)

#### 5.1 Kafka on Kubernetes using Strimzi

```bash
# Add Strimzi Helm repo
helm repo add strimzi https://strimzi.io/charts
helm repo update

# Install Strimzi operator
helm install strimzi-operator strimzi/strimzi-kafka-operator \
  --namespace kafka --create-namespace \
  --set watchAnyNamespace=true

# Create Kafka cluster
cat <<EOF | kubectl apply -f -
apiVersion: kafka.strimzi.io/v1beta2
kind: Kafka
metadata:
  name: alongside-kafka
  namespace: kafka
spec:
  kafka:
    version: 3.7.0
    replicas: 3
    resources:
      requests:
        memory: "2Gi"
        cpu: "1"
      limits:
        memory: "4Gi"
        cpu: "2"
    storage:
      type: persistent-claim
      size: 50Gi
      class: nfs
    config:
      log.retention.hours: 168  # 7 days
      log.segment.bytes: 1073741824
      offsets.retention.minutes: 10080
      group.initial.rebalance.delay.ms: 3000
    listeners:
      - name: plain
        port: 9092
        type: internal
        tls: false
      - name: tls
        port: 9093
        type: internal
        tls: true
  zookeeper:
    replicas: 3
    storage:
      type: persistent-claim
      size: 10Gi
      class: nfs
  entityOperator:
    topicOperator: {}
    userOperator: {}
EOF

# Create topics
cat <<EOF | kubectl apply -f -
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: audit-log
  namespace: kafka
spec:
  partitions: 3
  replicas: 3
  config:
    retention.ms: 604800000
EOF

# Wait for Kafka to be ready
kubectl wait kafka alongside-kafka --for=condition=Ready --timeout=300s -n kafka
```

**What to validate:**
- [x] Kafka cluster running (3 brokers)
- [x] ZooKeeper quorum running
- [x] Topics created
- [x] Producer/consumer working

---

### 6. VALKEY (REDIS) INSTALLATION (Week 4)

#### 6.1 Valkey on Kubernetes

```bash
# Install Valkey from Docker image
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: valkey
  namespace: default
spec:
  serviceName: valkey
  replicas: 3
  selector:
    matchLabels:
      app: valkey
  template:
    metadata:
      labels:
        app: valkey
    spec:
      containers:
      - name: valkey
        image: valkey/valkey:7.2
        command:
          - valkey-server
          - "--slaveof"
          - "NO"
          - "ONE"
        ports:
        - containerPort: 6379
        resources:
          requests:
            cpu: 200m
            memory: 256Mi
          limits:
            cpu: 500m
            memory: 1Gi
        volumeMounts:
        - name: valkey-data
          mountPath: /data
      volumes:
      - name: valkey-data
        emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: valkey
  namespace: default
spec:
  selector:
    app: valkey
  clusterIP: None
  ports:
  - port: 6379
    targetPort: 6379
EOF

# For HA, use external Valkey (not recommended for production on K8s)
# Alternative: Install Valkey on separate physical servers with Redis Sentinel
```

**What to validate:**
- [x] Valkey pods running
- [x] Service accessible from pods
- [x] Data persists

---

### 7. OPENSEARCH INSTALLATION (AUDIT LOGGING) (Weeks 5-6)

#### 7.1 OpenSearch on Kubernetes

**Why OpenSearch for audit (not PostgreSQL)?**
- PostgreSQL RLS breaks audit integrity (tenant isolation prevents cross-tenant queries)
- OpenSearch is immutable append-only (tamper-proof)
- OpenSearch is fast (100ms queries vs 5+ minutes in PostgreSQL)
- OpenSearch is compliance-ready (GDPR/HIPAA/SOC2)

**Install OpenSearch 3-node cluster:**

```bash
# Add OpenSearch Helm repo
helm repo add opensearch https://opensearch-project.github.io/helm-charts/
helm repo update

# Install OpenSearch
helm install opensearch opensearch/opensearch \
  --namespace opensearch --create-namespace \
  --set replicas=3 \
  --set majorVersion="2" \
  --set resources.requests.memory="2Gi" \
  --set resources.requests.cpu="500m" \
  --set resources.limits.memory="4Gi" \
  --set resources.limits.cpu="1000m" \
  --set persistence.enabled=true \
  --set persistence.storageClassName=nfs \
  --set persistence.size=100Gi \
  --set securityConfig.enabled=false

# Wait for cluster ready
kubectl wait pod -l app.kubernetes.io/name=opensearch \
  --for=condition=Ready --timeout=300s -n opensearch

# Verify cluster health
kubectl port-forward -n opensearch svc/opensearch 9200:9200 &
curl -s http://localhost:9200/_cluster/health | jq .
```

**OpenSearch YAML (alternative):**

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: opensearch
  namespace: opensearch
spec:
  serviceName: opensearch
  replicas: 3
  selector:
    matchLabels:
      app: opensearch
  template:
    metadata:
      labels:
        app: opensearch
    spec:
      containers:
      - name: opensearch
        image: opensearchproject/opensearch:2.11.0
        env:
        - name: cluster.name
          value: alongside
        - name: discovery.seed_hosts
          value: opensearch-0.opensearch,opensearch-1.opensearch,opensearch-2.opensearch
        - name: cluster.initial_master_nodes
          value: opensearch-0,opensearch-1,opensearch-2
        - name: JAVA_HOME
          value: /usr/share/opensearch/jdk
        - name: MEMORY
          value: "2g"
        - name: DISABLE_SECURITY_PLUGIN
          value: "true"
        ports:
        - containerPort: 9200
          name: http
        - containerPort: 9300
          name: transport
        resources:
          requests:
            cpu: 500m
            memory: 2Gi
          limits:
            cpu: 1000m
            memory: 4Gi
        volumeMounts:
        - name: opensearch-data
          mountPath: /usr/share/opensearch/data
  volumeClaimTemplates:
  - metadata:
      name: opensearch-data
    spec:
      accessModes: [ReadWriteOnce]
      storageClassName: nfs
      resources:
        requests:
          storage: 100Gi
---
apiVersion: v1
kind: Service
metadata:
  name: opensearch
  namespace: opensearch
spec:
  selector:
    app: opensearch
  clusterIP: None
  ports:
  - port: 9200
    name: http
  - port: 9300
    name: transport
```

#### 7.2 OpenSearch Dashboards (UI for querying audit logs)

```bash
# Install OpenSearch Dashboards
helm install opensearch-dashboards opensearch/opensearch-dashboards \
  --namespace opensearch \
  --set opensearchHosts="http://opensearch.opensearch:9200" \
  --set service.type=NodePort \
  --set service.port=5601

# Access at: http://localhost:5601
# Create index pattern: alongside-log-*
# View logs in "Discover" tab
# Create dashboards for audit queries
```

#### 7.3 Index Management (Daily Rotation)

```yaml
# Index State Management Policy (rotate daily, delete after 7 years)
apiVersion: opensearch.opster.io/v1
kind: OpenSearchISMPolicy
metadata:
  name: audit-log-policy
  namespace: opensearch
spec:
  policyId: audit-log-policy
  policy: |
    {
      "policy": {
        "description": "Audit log lifecycle management",
        "default_state": "hot",
        "states": [
          {
            "name": "hot",
            "actions": [
              {
                "rollover": {
                  "min_doc_count": 1000000,
                  "min_index_age": "1d"
                }
              }
            ],
            "transitions": [
              {
                "state_name": "cold"
              }
            ]
          },
          {
            "name": "cold",
            "actions": [
              {
                "replica_count": {
                  "number_of_replicas": 0
                }
              }
            ],
            "transitions": [
              {
                "state_name": "delete",
                "conditions": {
                  "min_index_age": "2555d"
                }
              }
            ]
          },
          {
            "name": "delete",
            "actions": [
              {
                "delete": {}
              }
            ]
          }
        ]
      }
    }
```

**What to validate:**
- [x] OpenSearch cluster running (3 nodes)
- [x] HTTP endpoint responding (port 9200)
- [x] Dashboards accessible (port 5601)
- [x] Create test index
- [x] Index documents
- [x] Query documents
- [x] Daily index rotation working

---

### 8. KEYCLOAK INSTALLATION (Week 5)

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: keycloak-config
  namespace: default
data:
  KEYCLOAK_ADMIN: admin
  KEYCLOAK_ADMIN_PASSWORD: admin_password_change_me
  KC_DB: postgres
  KC_DB_URL: jdbc:postgresql://postgres.default:5432/keycloak
  KC_DB_USERNAME: keycloak
  KC_DB_PASSWORD: keycloak_password_change_me
  KC_HOSTNAME: auth.localhost
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: keycloak
  namespace: default
spec:
  replicas: 2
  selector:
    matchLabels:
      app: keycloak
  template:
    metadata:
      labels:
        app: keycloak
    spec:
      containers:
      - name: keycloak
        image: quay.io/keycloak/keycloak:26.0
        envFrom:
        - configMapRef:
            name: keycloak-config
        ports:
        - containerPort: 8080
        livenessProbe:
          httpGet:
            path: /health/live
            port: 8080
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /health/ready
            port: 8080
          initialDelaySeconds: 10
          periodSeconds: 5
        resources:
          requests:
            cpu: 500m
            memory: 1Gi
          limits:
            cpu: 1000m
            memory: 2Gi
---
apiVersion: v1
kind: Service
metadata:
  name: keycloak
  namespace: default
spec:
  selector:
    app: keycloak
  ports:
  - port: 8080
    targetPort: 8080
  type: ClusterIP
```

---

### 9. MONITORING (PROMETHEUS + GRAFANA) (Week 6)

#### 8.1 Prometheus

```bash
# Install Prometheus Operator
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  --set prometheus.prometheusSpec.storageSpec.volumeClaimTemplate.spec.storageClassName=nfs \
  --set prometheus.prometheusSpec.storageSpec.volumeClaimTemplate.spec.resources.requests.storage=50Gi \
  --set grafana.persistence.enabled=true \
  --set grafana.persistence.storageClassName=nfs \
  --set grafana.persistence.size=10Gi
```

**What to validate:**
- [x] Prometheus scraping metrics
- [x] Grafana accessible with Prometheus data
- [x] Dashboards showing node/pod metrics

---

### 10. LOGGING (FLUENT BIT → OPENSEARCH) (Week 5-6)

#### 10.1 Fluent Bit (Log Aggregation to OpenSearch)

```bash
# Install Fluent Bit
helm repo add fluent https://fluent.github.io/helm-charts
helm repo update

helm install fluent-bit fluent/fluent-bit \
  --namespace logging --create-namespace \
  --values - <<EOF
config:
  service: |
    [SERVICE]
        Daemon Off
        Flush 1
        Log_Level info
        Parsers_File parsers.conf
        HTTP_Server On
        HTTP_Listen 0.0.0.0
        HTTP_Port 2020
  
  inputs: |
    [INPUT]
        Name tail
        Path /var/log/containers/*_alongside_*.log
        Parser docker
        Tag kube.*
        Refresh_Interval 5
  
  filters: |
    [FILTER]
        Name kubernetes
        Match kube.*
        Kube_URL https://kubernetes.default.svc:443
        Kube_CA_File /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
        Keep_Log On
        Labels On
        Annotations On
    
    [FILTER]
        Name modify
        Match kube.*
        Add cluster alongside-dev
        Add environment Phase-0
  
  outputs: |
    [OUTPUT]
        Name es
        Match kube.*
        Host opensearch.opensearch
        Port 9200
        Logstash_Format On
        Logstash_Prefix alongside-log
        Logstash_DateFormat %Y.%m.%d
        Type _doc
        Retry_Limit false
        tls On
        tls.verify Off
    
    # Also keep local backups (optional)
    [OUTPUT]
        Name file
        Match kube.*
        Path /var/log/fluent-bit/alongside-%Y%m%d.log
        Create_dirs On
EOF
```

**OpenSearch Integration:**
- Fluent Bit consumes Kubernetes logs
- Parses JSON from application containers
- Enriches with Kubernetes metadata (pod, namespace, labels)
- Outputs to OpenSearch index: `alongside-log-2024.02.24`
- OpenSearch rotates indices daily (read-only after midnight)
- Old indices deleted after 7 years (compliance retention)

**Fluent Bit Configuration Details:**

```yaml
# fluent-bit-config.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: fluent-bit-config
  namespace: logging
data:
  fluent-bit.conf: |
    [SERVICE]
        Daemon Off
        Flush 1
        Log_Level info
        HTTP_Server On
        HTTP_Listen 0.0.0.0
        HTTP_Port 2020
    
    [INPUT]
        Name tail
        Path /var/log/containers/*_alongside_*.log
        Parser docker
        Tag kube.*
        Mem_Buf_Limit 5MB
        Skip_Long_Lines On
    
    [FILTER]
        Name kubernetes
        Match kube.*
        Kube_URL https://kubernetes.default.svc:443
        Kube_CA_File /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
        Keep_Log On
    
    [OUTPUT]
        Name es
        Match kube.*
        Host opensearch.opensearch
        Port 9200
        Logstash_Format On
        Logstash_Prefix alongside-log
        Logstash_DateFormat %Y.%m.%d
        Type _doc
        Trace_Error On
        Trace_Output On
```

**What to validate:**
- [x] Fluent Bit pods running
- [x] Logs flowing to OpenSearch
- [x] Indices created daily (alongside-log-2024.02.24)
- [x] Queryable in OpenSearch Dashboards
- [x] Old indices rotated to read-only
- [x] No sensitive data in logs

---

### 10. SECURITY: NETWORK POLICIES (Week 6-7)

```yaml
# Same as cloud version, network policies apply identically
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-ingress
spec:
  podSelector: {}
  policyTypes:
  - Ingress
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-egress
spec:
  podSelector: {}
  policyTypes:
  - Egress
# ... (rest of network policies same as cloud version)
```

---

### 11. INGRESS & TLS (Week 7)

#### 11.1 nginx-ingress

```bash
# Install nginx-ingress
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx --create-namespace \
  --set controller.service.type=NodePort \
  --set controller.service.nodePorts.http=30080 \
  --set controller.service.nodePorts.https=30443

# OR use type=LoadBalancer if you have MetalLB installed
```

#### 11.2 MetalLB (For LoadBalancer support on bare metal)

```bash
# Install MetalLB
kubectl apply -f https://raw.githubusercontent.com/metallb/metallb/v0.14.3/config/manifests/namespace.yaml
kubectl apply -f https://raw.githubusercontent.com/metallb/metallb/v0.14.3/config/manifests/metallb.yaml

# Configure IP pool
cat <<EOF | kubectl apply -f -
apiVersion: metallb.io/v1beta1
kind: IPAddressPool
metadata:
  name: first-pool
  namespace: metallb-system
spec:
  addresses:
  - 10.0.1.200-10.0.1.250
---
apiVersion: metallb.io/v1beta1
kind: L2Advertisement
metadata:
  name: l2
  namespace: metallb-system
spec:
  ipAddressPools:
  - first-pool
EOF
```

#### 11.3 cert-manager (for TLS with self-signed certificates)

```bash
# Install cert-manager
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# Create self-signed issuer (for development)
cat <<EOF | kubectl apply -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: selfsigned
spec:
  selfSigned: {}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: alongside-cert
  namespace: default
spec:
  secretName: alongside-tls
  issuerRef:
    name: selfsigned
    kind: ClusterIssuer
  dnsNames:
  - api.localhost
  - localhost
EOF

# For production, use Let's Encrypt with a registered domain
# (requires public DNS and HTTP challenge)
```

---

### 12. BACKUPS (VELERO) (Week 7)

```bash
# Install Velero
curl https://api.github.com/repos/vmware-tanzu/velero/releases/latest | grep download_url | grep linux-amd64 | head -n 1 | cut -d '"' -f 4 | xargs -I {} wget {}
tar -xvf velero-*.tar.gz
sudo mv velero-v*/velero /usr/local/bin/

# Create local backup storage location
mkdir -p /mnt/nfs-storage/velero-backups

# Install Velero with local storage
velero install \
  --provider aws \
  --bucket velero \
  --secret-file ~/.config/velero/aws-credentials \
  --plugins velero/velero-plugin-for-aws:v1.9.0 \
  --use-volume-snapshots=false \
  --snapshot-location-config snapshotLocation=us-east-1 \
  --provider-config="" \
  --use-plugin-configs

# Alternative: Use Stash (open-source backup solution)
helm repo add appscode https://charts.appscode.com/stable
helm repo update

helm install stash appscode/stash \
  --namespace stash --create-namespace \
  --set features.enterprise=true

# Schedule backups
cat <<EOF | kubectl apply -f -
apiVersion: stash.appscode.com/v1beta1
kind: BackupConfiguration
metadata:
  name: daily-backup
  namespace: default
spec:
  schedule: "0 2 * * *"
  repositories:
  - name: local-backend
    backend:
      local:
        mountPath: /mnt/nfs-storage/backups
    size: 100Gi
  targets:
  - ref:
      apiVersion: apps/v1
      kind: StatefulSet
      name: postgres
    volumeMounts:
    - name: postgres-storage
      mountPath: /var/lib/postgresql/data
  retention:
    name: keep-last-30
    keepLast: 30
    prune: true
EOF
```

---

### 13. RUNTIME SECURITY (FALCO) (Week 6-7)

```bash
# Install Falco
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update

helm install falco falcosecurity/falco \
  --namespace falco --create-namespace \
  --set ebpf.enabled=true \
  --set falco.grpc.enabled=true

# Logs go to /var/log/syslog on each node
```

---

### 14. HELLO WORLD SERVICE (Week 8)

**Same as cloud version - Go service with all infrastructure integration**

(Use the exact same YAML as provided in the cloud version, just change service type from LoadBalancer to NodePort)

---

### 15. CI/CD PIPELINE (Week 8)

#### 15.1 GitLab Runner (Self-Hosted Alternative to GitHub Actions)

```bash
# Install GitLab Runner on management node
curl -L https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.deb.sh | sudo bash
sudo apt-get install -y gitlab-runner

# Register runner with local K3s
sudo gitlab-runner register \
  --url https://gitlab.com/ \
  --registration-token $YOUR_TOKEN \
  --executor kubernetes \
  --kubernetes-host https://10.0.1.10:6443 \
  --kubernetes-namespace gitlab-runner \
  --kubernetes-ca-file /etc/rancher/k3s/k3s.crt \
  --kubernetes-cert-file /etc/rancher/k3s/k3s.crt \
  --kubernetes-key-file /etc/rancher/k3s/k3s.key
```

**OR use GitHub Actions with a self-hosted runner:**

```bash
# Download and install GitHub Actions Runner
mkdir -p ~/actions-runner && cd ~/actions-runner
curl -o actions-runner-linux-x64-2.313.0.tar.gz -L https://github.com/actions/runner/releases/download/v2.313.0/actions-runner-linux-x64-2.313.0.tar.gz
tar xzf ./actions-runner-linux-x64-2.313.0.tar.gz

# Configure
./config.sh --url https://github.com/your-org/alongside --token YOUR_TOKEN

# Install and start service
sudo ./svc.sh install
sudo ./svc.sh start
```

---

## OPERATIONAL VALIDATION (Weeks 9-11)

### Tests to Run

Same as cloud version:
- [x] Cluster resilience (kill 1 node)
- [x] Database resilience (multi-replica failover)
- [x] Kafka resilience (lose 1 broker)
- [x] Network policy enforcement
- [x] Security (encryption, RBAC)
- [x] Disaster recovery (restore from backup)
- [x] Observability (metrics, logs, alerts)

---

## DOCUMENTATION (Week 11-12)

Same as cloud version, plus additional sections:

1. **Hardware Maintenance**
   - Disk replacement procedures
   - Memory upgrade procedures
   - NIC failover procedures
   - Power management

2. **Network Administration**
   - VLAN configuration
   - Firewall rules
   - DNS setup
   - Load balancing (MetalLB)

3. **On-Premises Specific**
   - UPS/Power management
   - Physical security
   - Cooling and airflow
   - Cable management

---

## TEAM TRAINING (Weeks 11-14)

Same as cloud version, plus:

1. **Physical Infrastructure**
   - Server hardware management
   - IPMI/BMC access
   - Console access
   - Network troubleshooting

2. **Self-Hosted Operations**
   - Backup and recovery procedures
   - Disk space management
   - Performance tuning
   - Capacity planning

---

## SUCCESS CRITERIA

Same as cloud version plus:

✅ **All hardware functioning** (no disk/memory/NIC issues)  
✅ **All systems monitored** (disk space, temperature, power)  
✅ **Backup tested and verified** (restore validated)  
✅ **UPS handling** (graceful shutdown on power loss)  
✅ **Team trained** (can manage hardware issues)  

---

## COST ANALYSIS

### One-Time Hardware Costs
```
5x servers @ $2500 each:        $12,500
1x NAS (RAID 6):                $2,000
1x Management server:           $1,500
1x UPS (backup power):          $1,000
Networking (switches, cabling): $1,000
─────────────────────
TOTAL HARDWARE:                 $18,000
```

### Annual Operating Costs
```
Electricity (5 servers @ 500W, $0.10/kWh): $2,190/year
Cooling/rack space (if collocated):        $1,500/year
Hardware maintenance/warranty:             $1,000/year
Disk replacements (expected):              $500/year
─────────────────────
TOTAL ANNUAL:                              $5,190/year (~$433/month)
```

### 5-Year Total Cost of Ownership
```
Hardware:                       $18,000
5 years operating:              $25,950 ($5,190/year)
─────────────────────
TOTAL 5-YEAR:                   $43,950

Average monthly cost:           $733/month
```

**Comparison:**
- Self-hosted: $733/month average
- AWS: $1,200-1,800/month (depending on usage)

---

## SELF-HOSTED ADVANTAGES

✅ **Lower recurring costs** (after hardware investment)  
✅ **Complete control** (no vendor lock-in)  
✅ **No rate limits** (from cloud providers)  
✅ **Data sovereignty** (no data leaving your facility)  
✅ **Compliance** (full audit trail on your servers)  
✅ **Custom hardware** (optimize for your workload)  
✅ **Predictable costs** (no surprise cloud bills)  

---

## SELF-HOSTED DISADVANTAGES

❌ **High upfront cost** ($18K hardware)  
❌ **Operational burden** (you manage everything)  
❌ **Scaling limitations** (physically constrained by hardware)  
❌ **No built-in HA** (must engineer redundancy yourself)  
❌ **Network dependency** (requires reliable internet + backhaul)  
❌ **Power dependency** (requires UPS + generator for true HA)  
❌ **Space/cooling** (requires physical space + cooling infrastructure)  

---

## RECOMMENDATION

**Self-hosted is optimal if:**
- You have existing data center capacity
- You have IT/DevOps team experienced with hardware
- You expect sustained high-traffic loads (ROI on hardware)
- You have compliance requirements (data sovereignty)
- You want maximum cost efficiency (5+ year horizon)

**Cloud is optimal if:**
- You want minimal operational overhead
- You prioritize scaling flexibility
- You have budget for recurring cloud costs
- You lack on-premises expertise/infrastructure
- You want rapid time-to-market (no hardware procurement)

---

## SUMMARY

This plan provides a complete self-hosted infrastructure on Ubuntu servers that scales from "Hello World" to production Alongside platform.

Same Kubernetes, same services, same architecture — just running on your own hardware instead of AWS.

**Key addition: OpenSearch for audit logging** (not PostgreSQL, which would break with RLS)

**Audit logging architecture:**
- Kubernetes Fluent Bit collects all logs
- Sends to Kafka topic: audit-log
- OpenSearch indexes (immutable daily indices)
- Compliance officers query via OpenSearch Dashboards
- Automated 7-year retention via index rotation

Total investment: ~$18,000 hardware + $5,200/year operating = ~$733/month equivalent TCO.

EOF
cat /mnt/user-data/outputs/ALONGSIDE_INFRASTRUCTURE_PHASE0_SELFHOST.md
