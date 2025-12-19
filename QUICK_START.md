# Quick Start Guide

## Prerequisites Installation (One-time setup on EC2)

```bash
# 1. Install Docker
sudo yum update -y
sudo yum install docker -y
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ec2-user
# Log out and log back in

# 2. Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# 3. Install minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# 4. Install ngrok
wget https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz
tar xvzf ngrok-v3-stable-linux-amd64.tgz
sudo mv ngrok /usr/local/bin/
ngrok config add-authtoken YOUR_AUTHTOKEN
```

## Deployment (After prerequisites)

```bash
# 1. Start minikube
minikube start

# 2. Set Docker environment
eval $(minikube docker-env)

# 3. Build web app image
docker build -t web-app:latest .

# 4. Deploy everything
kubectl apply -f k8s/postgres-pvc.yaml
kubectl apply -f k8s/postgres-deployment.yaml
kubectl apply -f k8s/postgres-service.yaml
kubectl apply -f k8s/web-deployment.yaml
kubectl apply -f k8s/web-service.yaml
kubectl apply -f k8s/web-hpa.yaml

# 5. Wait for pods to be ready
kubectl wait --for=condition=available --timeout=120s deployment/postgres-deployment
kubectl wait --for=condition=available --timeout=120s deployment/web-deployment
```

## Setup ngrok Tunnels

### Terminal 1 - Web Application
```bash
MINIKUBE_IP=$(minikube ip)
ngrok http $MINIKUBE_IP:30080
```
**Copy the ngrok URL (e.g., https://abc123.ngrok.io)**

### Terminal 2 - Minikube Dashboard
```bash
# In one terminal, start dashboard
minikube dashboard

# In another terminal, tunnel to dashboard
ngrok http 8001
```
**Copy the ngrok URL for dashboard**

## Verify Deployment

```bash
# Check all resources
kubectl get all
kubectl get pvc
kubectl get hpa

# Check pod logs
kubectl logs -f deployment/web-deployment
kubectl logs -f deployment/postgres-deployment
```

## Test Auto-Scaling

```bash
# Generate load
MINIKUBE_IP=$(minikube ip)
ab -n 10000 -c 100 http://$MINIKUBE_IP:30080/

# Watch scaling
watch kubectl get pods
watch kubectl get hpa
```

## Access Points

- **Web App (Local)**: http://$(minikube ip):30080
- **Web App (ngrok)**: https://your-ngrok-url.ngrok.io
- **Dashboard (ngrok)**: https://your-dashboard-ngrok-url.ngrok.io

