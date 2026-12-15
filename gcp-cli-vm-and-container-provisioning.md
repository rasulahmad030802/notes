# GCP Provisioning Guide: Virtual Machines and Containers via gcloud CLI

A technical reference for provisioning Linux (Ubuntu, RHEL) and Windows Server virtual machines, as well as deploying containerized workloads on Google Cloud Platform (GCP) using the `gcloud` command-line interface.

## Table of Contents

- [1. Prerequisites and Environment Setup](#1-prerequisites-and-environment-setup)
- [2. Virtual Machine Provisioning (Compute Engine)](#2-virtual-machine-provisioning-compute-engine)
  - [2.1 Ubuntu Linux](#21-ubuntu-linux)
  - [2.2 Red Hat Enterprise Linux (RHEL)](#22-red-hat-enterprise-linux-rhel)
  - [2.3 Windows Server](#23-windows-server)
- [3. Container Deployment](#3-container-deployment)
  - [3.1 Cloud Run (Serverless)](#31-cloud-run-serverless)
  - [3.2 Compute Engine (Container-Optimized OS)](#32-compute-engine-container-optimized-os)
  - [3.3 Google Kubernetes Engine (GKE Autopilot)](#33-google-kubernetes-engine-gke-autopilot)
- [4. Lifecycle Management and Cleanup](#4-lifecycle-management-and-cleanup)

---

## 1. Prerequisites and Environment Setup

Ensure the [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) is installed. Authenticate and configure default project, region, and zone variables before creating resources.

```bash
# Authenticate with GCP
gcloud auth login

# Set target project
gcloud config set project YOUR_PROJECT_ID

# Set default compute region and zone
gcloud config set compute/region us-central1
gcloud config set compute/zone us-central1-a

# Enable required APIs
gcloud services enable \
  compute.googleapis.com \
  run.googleapis.com \
  container.googleapis.com
```

Verify active configuration:

```bash
gcloud config list
```

---

## 2. Virtual Machine Provisioning (Compute Engine)

### Supported OS Image Reference

| Operating System | Image Family | Image Project | Default Access Protocol |
| :--- | :--- | :--- | :--- |
| Ubuntu 24.04 LTS | `ubuntu-2404-lts-amd64` | `ubuntu-os-cloud` | SSH (TCP 22) |
| RHEL 9 | `rhel-9` | `rhel-cloud` | SSH (TCP 22) |
| Windows Server 2022 | `windows-2022` | `windows-cloud` | RDP (TCP 3389) |

> **Note:** To inspect all available public images for a specific project, run:
> `gcloud compute images list --project=<IMAGE_PROJECT>`

---

### 2.1 Ubuntu Linux

Provision an Ubuntu 24.04 LTS instance with a 20 GB balanced persistent disk:

```bash
gcloud compute instances create ubuntu-vm \
  --machine-type=e2-medium \
  --image-family=ubuntu-2404-lts-amd64 \
  --image-project=ubuntu-os-cloud \
  --boot-disk-size=20GB \
  --boot-disk-type=pd-balanced \
  --tags=http-server,https-server
```

Connect via SSH:

```bash
gcloud compute ssh ubuntu-vm
```

---

### 2.2 Red Hat Enterprise Linux (RHEL)

Provision a RHEL 9 instance. On-demand RHEL images on GCP include pay-as-you-go licensing managed by Google Cloud.

```bash
gcloud compute instances create rhel-vm \
  --machine-type=e2-medium \
  --image-family=rhel-9 \
  --image-project=rhel-cloud \
  --boot-disk-size=20GB \
  --boot-disk-type=pd-balanced
```

Connect via SSH:

```bash
gcloud compute ssh rhel-vm
```

---

### 2.3 Windows Server

Provision a Windows Server 2022 instance. Windows Server requires a minimum boot disk size of 50 GB.

```bash
gcloud compute instances create windows-vm \
  --machine-type=e2-standard-2 \
  --image-family=windows-2022 \
  --image-project=windows-cloud \
  --boot-disk-size=50GB \
  --boot-disk-type=pd-ssd \
  --tags=rdp-server
```

Allow RDP traffic (TCP 3389) if a default RDP rule does not exist in your VPC:

```bash
gcloud compute firewall-rules create allow-rdp \
  --allow=tcp:3389 \
  --target-tags=rdp-server \
  --source-ranges=YOUR_PUBLIC_IP/32
```

Generate Windows credentials and retrieve the external IP address:

```bash
# Create user and generate initial password
gcloud compute reset-windows-password windows-vm --user=admin-user

# Retrieve external IP address
gcloud compute instances describe windows-vm \
  --format='get(networkInterfaces[0].accessConfigs[0].natIP)'
```

Use any standard RDP client with the returned external IP, username, and password to connect.

---

## 3. Container Deployment

### Deployment Model Comparison

| Service | Management Overhead | Best Suited For |
| :--- | :--- | :--- |
| **Cloud Run** | Minimal (Serverless) | Stateless HTTP services, APIs, event-driven workloads |
| **Compute Engine (COS)** | Moderate (VM-level) | Single-container workloads requiring direct VM/network control |
| **GKE Autopilot** | Managed Kubernetes | Multi-container microservices, orchestration, custom networking |

---

### 3.1 Cloud Run (Serverless)

Deploy a container image directly to a managed HTTPS endpoint without provisioning underlying VMs:

```bash
gcloud run deploy nginx-service \
  --image=docker.io/library/nginx:latest \
  --region=us-central1 \
  --port=80 \
  --cpu=1 \
  --memory=512Mi \
  --allow-unauthenticated
```

Retrieve the deployed service URL:

```bash
gcloud run services describe nginx-service \
  --region=us-central1 \
  --format='value(status.url)'
```

---

### 3.2 Compute Engine (Container-Optimized OS)

Run a container on a dedicated virtual machine backed by Google's Container-Optimized OS (COS):

```bash
gcloud compute instances create-with-container container-vm \
  --machine-type=e2-medium \
  --container-image=docker.io/library/nginx:latest \
  --tags=http-server
```

Open port 80 for inbound HTTP traffic:

```bash
gcloud compute firewall-rules create allow-http \
  --allow=tcp:80 \
  --target-tags=http-server
```

---

### 3.3 Google Kubernetes Engine (GKE Autopilot)

Provision a fully managed GKE Autopilot cluster and deploy a containerized application via `kubectl`:

```bash
# Create GKE Autopilot cluster
gcloud container clusters create-auto app-cluster \
  --region=us-central1

# Fetch kubeconfig credentials
gcloud container clusters get-credentials app-cluster \
  --region=us-central1

# Deploy container workload
kubectl create deployment nginx-app \
  --image=nginx:latest \
  --replicas=2

# Expose deployment via an external LoadBalancer
kubectl expose deployment nginx-app \
  --type=LoadBalancer \
  --port=80 \
  --target-port=80

# Check external IP assignment
kubectl get service nginx-app
```

---

## 4. Lifecycle Management and Cleanup

### Inspect Resources

```bash
gcloud compute instances list
gcloud run services list
gcloud container clusters list
```

### Stop and Start Virtual Machines

```bash
gcloud compute instances stop ubuntu-vm rhel-vm windows-vm
gcloud compute instances start ubuntu-vm rhel-vm windows-vm
```

### Delete Resources

Remove all provisioned resources to prevent ongoing billing charges:

```bash
# Delete Compute Engine VMs
gcloud compute instances delete ubuntu-vm rhel-vm windows-vm container-vm --quiet

# Delete Cloud Run service
gcloud run services delete nginx-service --region=us-central1 --quiet

# Delete GKE cluster
gcloud container clusters delete app-cluster --region=us-central1 --quiet

# Delete custom firewall rules
gcloud compute firewall-rules delete allow-http allow-rdp --quiet
```