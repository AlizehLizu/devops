# Step-by-Step Deployment Guide

## Phase 1: Prepare Your AWS EC2 Instance

### 1. Launch an EC2 Instance
- Go to AWS Console → EC2 → Launch Instance
- Choose Amazon Linux 2023 or Ubuntu 22.04
- Instance type: t2.medium or larger (minikube needs resources)
- Configure security group to allow:
  - SSH (port 22) from your IP
  - All traffic from your IP (for testing)
- Launch and note your instance's public IP

### 2. Connect to Your EC2 Instance
```bash
# On Windows (PowerShell or Git Bash)
ssh -i your-key.pem ec2-user@YOUR_EC2_IP

# Replace YOUR_EC2_IP with your actual EC2 public IP
```

## Phase 2: Install Prerequisites on EC2

Run these commands on your EC2 instance:

### Install Docker
```bash
sudo yum update -y
sudo yum install docker -y
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ec2-user

# Log out and log back in for group changes
exit
# Then SSH back in
```

### Install kubectl
```bash
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
kubectl version --client
```

### Install minikube
```bash
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube
minikube version
```

### Install ngrok
```bash
# Download ngrok
wget https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz
tar xvzf ngrok-v3-stable-linux-amd64.tgz
sudo mv ngrok /usr/local/bin/
ngrok version

# Get your authtoken from https://dashboard.ngrok.com/get-started/your-authtoken
ngrok config add-authtoken YOUR_AUTHTOKEN_HERE
```

## Phase 3: Transfer Files to EC2

### Option A: Using SCP (from your local machine)
```bash
# From your local machine (Windows PowerShell or Git Bash)
scp -i your-key.pem -r * ec2-user@YOUR_EC2_IP:/home/ec2-user/k8s-project/

# This copies all files to EC2
```

### Option B: Using Git (recommended)
```bash
# On EC2 instance
cd ~
git clone YOUR_REPO_URL
# Or create the files manually using nano/vim
```

### Option C: Manual File Creation
If you can't transfer files easily, you can copy-paste file contents using `nano` or `vim`:
```bash
# On EC2
mkdir k8s-project
cd k8s-project
nano app.py
# Paste content, save with Ctrl+X, then Y, then Enter
```

## Phase 4: Deploy on Minikube

### 1. Start Minikube
```bash
cd ~/k8s-project  # or wherever you put the files
minikube start --driver=docker
```

### 2. Configure Docker Environment
```bash
eval $(minikube docker-env)
```

### 3. Build Docker Image
```bash
docker build -t web-app:latest .
```

### 4. Deploy Database
```bash
# Create Persistent Volume Claim
kubectl apply -f k8s/postgres-pvc.yaml

# Wait a moment, then deploy PostgreSQL
kubectl apply -f k8s/postgres-deployment.yaml
kubectl apply -f k8s/postgres-service.yaml

# Wait for database to be ready (this may take 1-2 minutes)
kubectl wait --for=condition=available --timeout=180s deployment/postgres-deployment
```

### 5. Deploy Web Application
```bash
kubectl apply -f k8s/web-deployment.yaml
kubectl apply -f k8s/web-service.yaml

# Wait for web app to be ready
kubectl wait --for=condition=available --timeout=180s deployment/web-deployment
```

### 6. Deploy HorizontalPodAutoscaler
```bash
kubectl apply -f k8s/web-hpa.yaml
```

## Phase 5: Verify Deployment

```bash
# Check all resources
kubectl get all
kubectl get pvc
kubectl get hpa

# Check pod status
kubectl get pods

# Check services
kubectl get services

# View logs if needed
kubectl logs -f deployment/web-deployment
```

### Test Application Locally
```bash
# Get minikube IP
MINIKUBE_IP=$(minikube ip)
echo "Access web app at: http://$MINIKUBE_IP:30080"

# Test with curl
curl http://$MINIKUBE_IP:30080
```

## Phase 6: Set Up ngrok Tunnels

You'll need TWO terminal sessions (or use `screen`/`tmux`)

### Terminal 1: Web Application Tunnel
```bash
MINIKUBE_IP=$(minikube ip)
ngrok http $MINIKUBE_IP:30080
```

**Copy the Forwarding URL** (e.g., `https://abc123.ngrok.io`)
- This is your **Web Application ngrok URL**

### Terminal 2: Minikube Dashboard Tunnel

**First, start the dashboard:**
```bash
minikube dashboard
# This will start the dashboard (keep this running)
```

**In a NEW terminal session (Terminal 3), tunnel to dashboard:**
```bash
ngrok http 8001
```

**Copy the Forwarding URL** (e.g., `https://xyz789.ngrok.io`)
- This is your **Minikube Dashboard ngrok URL**

### Alternative: Use screen/tmux for multiple sessions
```bash
# Install screen
sudo yum install screen -y

# Start screen session 1 for web app tunnel
screen -S web-tunnel
MINIKUBE_IP=$(minikube ip)
ngrok http $MINIKUBE_IP:30080
# Press Ctrl+A then D to detach

# Start screen session 2 for dashboard
screen -S dashboard
minikube dashboard
# Press Ctrl+A then D to detach

# Start screen session 3 for dashboard tunnel
screen -S dashboard-tunnel
ngrok http 8001
# Press Ctrl+A then D to detach

# To reattach later: screen -r web-tunnel
```

## Phase 7: Test Everything

### Test Web Application
1. Open your web app ngrok URL in a browser
2. Add some tasks to verify database persistence
3. Check that the application loads correctly

### Test Auto-Scaling
```bash
# Install Apache Bench
sudo yum install httpd-tools -y

# Generate load
MINIKUBE_IP=$(minikube ip)
ab -n 10000 -c 100 http://$MINIKUBE_IP:30080/

# In another terminal, watch pods scale up
watch kubectl get pods
watch kubectl get hpa
```

### Test Dashboard
1. Open your dashboard ngrok URL in a browser
2. Navigate to Deployments → web-deployment
3. Verify you can see pods, services, and HPA

## Phase 8: Document Your URLs

Create a file with your ngrok URLs:

```bash
cat > SUBMISSION_URLS.txt << EOF
Web Application ngrok URL: https://your-web-ngrok-url.ngrok.io
Minikube Dashboard ngrok URL: https://your-dashboard-ngrok-url.ngrok.io

Deployment Date: $(date)
Minikube IP: $(minikube ip)
EOF

cat SUBMISSION_URLS.txt
```

## Troubleshooting

### If pods are not starting:
```bash
kubectl describe pod <pod-name>
kubectl logs <pod-name>
```

### If database connection fails:
```bash
# Check if PostgreSQL is running
kubectl get pods | grep postgres
kubectl logs deployment/postgres-deployment

# Check service
kubectl get svc postgres-service
```

### If HPA is not working:
```bash
# Check if metrics-server is running
kubectl get deployment metrics-server -n kube-system

# Enable metrics-server in minikube
minikube addons enable metrics-server
```

### To restart everything:
```bash
kubectl delete -f k8s/
# Wait a moment
kubectl apply -f k8s/
```

## Quick Commands Reference

```bash
# Get minikube IP
minikube ip

# View all resources
kubectl get all

# View pods
kubectl get pods -w

# View services
kubectl get svc

# View HPA
kubectl get hpa -w

# Access dashboard
minikube dashboard

# View logs
kubectl logs -f deployment/web-deployment
kubectl logs -f deployment/postgres-deployment

# Delete everything
kubectl delete -f k8s/
```

## Submission Checklist

- [ ] EC2 instance running with minikube
- [ ] All pods running (`kubectl get pods` shows all Running)
- [ ] Web application accessible via ngrok
- [ ] Database has persistent volume attached
- [ ] HPA is configured and working
- [ ] Minikube dashboard accessible via ngrok
- [ ] Both ngrok URLs documented and active

