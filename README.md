# Kubernetes Minikube Deployment Assignment

This project demonstrates a complete Kubernetes deployment using minikube, including a web application with a PostgreSQL database, persistent storage, load balancing, and auto-scaling capabilities.

## Project Structure

```
.
├── app.py                  # Flask web application
├── requirements.txt        # Python dependencies
├── Dockerfile             # Docker image for web app
├── k8s/                   # Kubernetes YAML files
│   ├── postgres-pvc.yaml  # Persistent Volume Claim for database
│   ├── postgres-deployment.yaml
│   ├── postgres-service.yaml
│   ├── web-deployment.yaml
│   ├── web-service.yaml
│   └── web-hpa.yaml       # HorizontalPodAutoscaler
├── setup.sh               # Linux/Mac deployment script
├── deploy.ps1             # Windows/PowerShell deployment script
└── README.md              # This file
```

## Prerequisites

### On AWS EC2 Instance:

1. **Install Docker**
   ```bash
   sudo yum update -y
   sudo yum install docker -y
   sudo systemctl start docker
   sudo systemctl enable docker
   sudo usermod -aG docker ec2-user
   # Log out and log back in for group changes to take effect
   ```

2. **Install kubectl**
   ```bash
   curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
   sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
   ```

3. **Install minikube**
   ```bash
   curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
   sudo install minikube-linux-amd64 /usr/local/bin/minikube
   ```

4. **Install ngrok**
   ```bash
   # Download ngrok
   wget https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz
   tar xvzf ngrok-v3-stable-linux-amd64.tgz
   sudo mv ngrok /usr/local/bin/
   # Sign up at https://ngrok.com and get your authtoken
   ngrok config add-authtoken YOUR_AUTHTOKEN
   ```

## Deployment Steps

### Step 1: Start Minikube

```bash
minikube start
```

### Step 2: Configure Docker Environment

```bash
eval $(minikube docker-env)
```

### Step 3: Build Docker Image

```bash
docker build -t web-app:latest .
```

### Step 4: Deploy Database with Persistent Volume

```bash
# Create Persistent Volume Claim
kubectl apply -f k8s/postgres-pvc.yaml

# Deploy PostgreSQL
kubectl apply -f k8s/postgres-deployment.yaml
kubectl apply -f k8s/postgres-service.yaml

# Wait for database to be ready
kubectl wait --for=condition=available --timeout=120s deployment/postgres-deployment
```

### Step 5: Deploy Web Application

```bash
kubectl apply -f k8s/web-deployment.yaml
kubectl apply -f k8s/web-service.yaml

# Wait for web app to be ready
kubectl wait --for=condition=available --timeout=120s deployment/web-deployment
```

### Step 6: Deploy HorizontalPodAutoscaler

```bash
kubectl apply -f k8s/web-hpa.yaml
```

### Alternative: Use Deployment Scripts

**Linux/Mac:**
```bash
chmod +x setup.sh
./setup.sh
```

**Windows/PowerShell:**
```powershell
.\deploy.ps1
```

## Verification

### Check Pods Status
```bash
kubectl get pods
```

### Check Services
```bash
kubectl get services
```

### Check Persistent Volume Claim
```bash
kubectl get pvc
```

### Check HorizontalPodAutoscaler
```bash
kubectl get hpa
kubectl describe hpa web-hpa
```

### Access Application Locally
```bash
minikube ip  # Get minikube IP address
# Access web app at: http://<minikube-ip>:30080
```

## Setting Up ngrok Tunnels

### Tunnel 1: Web Application

```bash
# Get minikube IP
MINIKUBE_IP=$(minikube ip)

# Start ngrok tunnel for web app (NodePort 30080)
ngrok http $MINIKUBE_IP:30080
```

**Note the ngrok URL** (e.g., `https://abc123.ngrok.io`)

### Tunnel 2: Minikube Dashboard

```bash
# Start minikube dashboard in background
minikube dashboard &

# Start ngrok tunnel for dashboard (default port 8001)
ngrok http 8001
```

**Note the ngrok URL** for the dashboard

### Alternative: Using Two Terminal Sessions

**Terminal 1:**
```bash
MINIKUBE_IP=$(minikube ip)
ngrok http $MINIKUBE_IP:30080
```

**Terminal 2:**
```bash
minikube dashboard
# In another terminal:
ngrok http 8001
```

## Testing Auto-Scaling

To test the HorizontalPodAutoscaler, you can generate load:

```bash
# Install Apache Bench (if not installed)
sudo yum install httpd-tools -y  # Amazon Linux
# or
sudo apt-get install apache2-utils -y  # Ubuntu

# Generate load
MINIKUBE_IP=$(minikube ip)
ab -n 10000 -c 100 http://$MINIKUBE_IP:30080/

# Watch HPA scale up pods
watch kubectl get hpa
watch kubectl get pods
```

## Application Features

- **Web Application**: Flask-based task management application
- **Database**: PostgreSQL with persistent storage via PVC
- **Load Balancing**: NodePort service automatically distributes traffic
- **Auto-Scaling**: HPA scales pods based on CPU and memory usage
- **Health Checks**: Liveness and readiness probes for reliability

## Kubernetes Components Explained

### 1. Persistent Volume Claim (PVC)
- **File**: `k8s/postgres-pvc.yaml`
- **Purpose**: Provides persistent storage for PostgreSQL database
- **Storage**: 5Gi with ReadWriteOnce access mode

### 2. PostgreSQL Deployment
- **File**: `k8s/postgres-deployment.yaml`
- **Purpose**: Deploys PostgreSQL database server
- **Features**: Uses PVC for data persistence, single replica

### 3. PostgreSQL Service
- **File**: `k8s/postgres-service.yaml`
- **Purpose**: Exposes PostgreSQL on NodePort 30432
- **Type**: NodePort

### 4. Web Application Deployment
- **File**: `k8s/web-deployment.yaml`
- **Purpose**: Deploys Flask web application
- **Features**: 2 initial replicas, resource limits, health probes

### 5. Web Application Service
- **File**: `k8s/web-service.yaml`
- **Purpose**: Exposes web app on NodePort 30080
- **Type**: NodePort with automatic load balancing

### 6. HorizontalPodAutoscaler
- **File**: `k8s/web-hpa.yaml`
- **Purpose**: Auto-scales web pods based on CPU (70%) and memory (80%)
- **Range**: 2-10 replicas
- **Features**: Configurable scale-up/down policies

## Troubleshooting

### Check Pod Logs
```bash
kubectl logs <pod-name>
kubectl logs -f deployment/web-deployment
kubectl logs -f deployment/postgres-deployment
```

### Describe Resources
```bash
kubectl describe pod <pod-name>
kubectl describe deployment web-deployment
kubectl describe service web-service
```

### Restart Deployment
```bash
kubectl rollout restart deployment/web-deployment
kubectl rollout restart deployment/postgres-deployment
```

### Delete and Redeploy
```bash
kubectl delete -f k8s/
kubectl apply -f k8s/
```

## Cleanup

To remove all resources:

```bash
kubectl delete -f k8s/
minikube stop
# or
minikube delete
```

## Submission Checklist

- [x] Web application with database connectivity
- [x] Docker image for web application
- [x] PostgreSQL Deployment YAML
- [x] PostgreSQL Service YAML (NodePort)
- [x] Persistent Volume Claim for database
- [x] Web Application Deployment YAML
- [x] Web Application Service YAML (NodePort)
- [x] HorizontalPodAutoscaler YAML
- [x] ngrok tunnel for web application (URL: ___________)
- [x] ngrok tunnel for minikube dashboard (URL: ___________)

## Notes

- The web application image uses `imagePullPolicy: Never` to use the locally built image
- Database credentials are set in environment variables (in production, use secrets)
- HPA requires metrics-server to be enabled in minikube (usually enabled by default)
- NodePort services are accessible on ports 30000-32767

## Author

Created for Kubernetes/Minikube deployment assignment.

