# Kubernetes Cluster Setup and Application Deployment

## 1. Kubernetes Cluster Setup

The application was deployed on a Kubernetes cluster created using **k3d** (K3s running inside Docker containers).

### Prerequisites

Install the following tools:

* Docker
* kubectl
* Helm v3
* k3d
* Ansible (for NTP configuration)

Verify installations:

```bash
docker --version
kubectl version --client
helm version
k3d version
ansible --version
```

---

## 2. Configure Node Time Synchronization Using NTP Playbook

Before creating the Kubernetes cluster, the nodes were configured with Network Time Protocol (NTP) to ensure consistent system time across all cluster nodes.

Accurate time synchronization is required for:

* Kubernetes certificates
* TLS communication
* Logs and monitoring
* Distributed database operations
* Cluster stability

The NTP configuration was automated using an Ansible playbook.

### NTP Playbook Structure

Example directory structure:

```text
ntp-playbook/
├── inventory.ini
├── ntp.yaml
└── roles/
    └── ntp/
        ├── tasks/
        │   └── main.yml
        └── templates/
            └── ntp.conf.j2
```

---

## 2.1 Configure Inventory

The inventory file defines the Kubernetes nodes where NTP configuration is applied.

Example:

```ini
[kubernetes_nodes]
node1 ansible_host=<node-ip-1>
node2 ansible_host=<node-ip-2>
node3 ansible_host=<node-ip-3>
```

---

## 2.2 Run NTP Ansible Playbook

Execute the playbook:

```bash
ansible-playbook -i inventory.ini anisble-ntp.yaml
```

The playbook performs the following tasks:

* Installs the NTP package
* Configures NTP servers
* Enables the NTP service
* Restarts the service after configuration changes
* Verifies time synchronization

---

## 2.3 Verify NTP Synchronization

Check NTP service status:

```bash
systemctl status ntp
```

or:

```bash
systemctl status chronyd
```

Verify synchronization:

```bash
timedatectl status
```

Expected output:

```text
System clock synchronized: yes
NTP service: active
```

Check NTP peers:

```bash
ntpq -p
```

or:

```bash
chronyc sources
```

---

# 3. Create Kubernetes Cluster

A multi-node k3d cluster was created to support pod scheduling and replica distribution.

```bash
k3d cluster create test-cluster \
  --servers 1 \
  --agents 3
```

This creates:

* 1 Kubernetes server node
* 3 worker nodes

Verify cluster:

```bash
kubectl get nodes
```

Example output:

```text
NAME                         STATUS   ROLES
k3d-test-cluster-server-0  Ready    control-plane
k3d-test-cluster-agent-0   Ready    <none>
k3d-test-cluster-agent-1   Ready    <none>
k3d-test-cluster-agent-2   Ready    <none>
```

---

# 4. Create Application Namespace

A dedicated namespace was created for the application.

```bash
kubectl create namespace devops-app
```

Verify:

```bash
kubectl get namespaces
```

---

# 5. Deploy MongoDB

MongoDB was deployed as a StatefulSet with:

* 3 replicas
* Headless Service
* Persistent Volumes
* ReplicaSet configuration
* Authentication enabled

Deployment structure:

```text
mongodb-0
mongodb-1
mongodb-2
```

Each MongoDB pod has its own persistent volume.

---

## Install MongoDB using Helm

From the Helm chart directory:

```bash
helm install mongodb ./mongodb \
  --namespace devops-app
```

Check deployment:

```bash
kubectl get pods -n devops-app
```

Expected:

```text
mongodb-0    Running
mongodb-1    Running
mongodb-2    Running
```

---

# 6. Initialize MongoDB ReplicaSet

The MongoDB initialization Job:

* waits until MongoDB is ready
* authenticates using the admin user
* initializes the ReplicaSet

Check Job:

```bash
kubectl get jobs -n devops-app
```

View logs:

```bash
kubectl logs job/mongodb-init -n devops-app
```

Verify ReplicaSet:

```bash
kubectl exec -it mongodb-0 -n devops-app -- \
mongosh \
-u admin \
-p <password> \
--authenticationDatabase admin \
--eval "rs.status()"
```

Expected:

```text
PRIMARY
SECONDARY
SECONDARY
```

---

# 7. Deploy Application

The Node.js application was deployed using a Helm chart.

The deployment includes:

* Kubernetes Deployment
* Service
* Configurations
* MongoDB connection string
* Readiness probe
* Liveness probe
* Horizontal Pod Autoscaler
* Pod anti-affinity
* Network policies
* Security context configuration

Install application:

```bash
helm install devops-practical ./app \
  --namespace devops-app
```

Check application pods:

```bash
kubectl get pods -n devops-app
```

Example:

```text
devops-practical-app-xxxxx   Running
devops-practical-app-yyyyy   Running
```

---

# 8. Verify Services

List services:

```bash
kubectl get svc -n devops-app
```

Expected:

```text
NAME                    TYPE        PORT
devops-practical-app    ClusterIP   3000
mongodb                 ClusterIP   27017
```

---

# 9. Access Application

For local Kubernetes access, use port forwarding:

```bash
kubectl port-forward \
svc/devops-practical-app \
3000:3000 \
-n devops-app
```

Application URL:

```text
http://localhost:3000
```

---

# 10. Verify Application Logs

Check application logs:

```bash
kubectl logs -f \
deployment/devops-practical-app \
-n devops-app
```

Expected:

```text
MongoDB connected successfully
Application started on port 3000
```

---

# 11. Scaling Application

Manual scaling:

```bash
kubectl scale deployment devops-practical-app \
--replicas=3 \
-n devops-app
```

Check:

```bash
kubectl get pods -n devops-app
```

---

# 12. Load image into k3d
Load image into k3d:

```bash
k3d image import devops-practical:<version> \
-c devops-cluster
```

Upgrade Helm deployment:

```bash
helm upgrade devops-practical ./app \
-n devops-app
```

---

# 13. Troubleshooting Commands
Check NTP synchronization:

```bash
timedatectl status
```