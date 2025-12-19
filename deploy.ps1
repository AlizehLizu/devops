# PowerShell script for Windows/Minikube deployment
# Run this script on your EC2 instance or local machine

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Kubernetes Minikube Setup Script" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

# Check if minikube is installed
if (-not (Get-Command minikube -ErrorAction SilentlyContinue)) {
    Write-Host "Minikube is not installed. Please install it first." -ForegroundColor Red
    Write-Host "Visit: https://minikube.sigs.k8s.io/docs/start/" -ForegroundColor Yellow
    exit 1
}

# Check if kubectl is installed
if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
    Write-Host "kubectl is not installed. Please install it first." -ForegroundColor Red
    exit 1
}

# Check if docker is installed
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "Docker is not installed. Please install it first." -ForegroundColor Red
    exit 1
}

Write-Host "Starting minikube..." -ForegroundColor Green
minikube start

Write-Host "Setting up Docker environment for minikube..." -ForegroundColor Green
minikube docker-env | Invoke-Expression

Write-Host "Building Docker image for web application..." -ForegroundColor Green
docker build -t web-app:latest .

Write-Host "Deploying PostgreSQL Persistent Volume Claim..." -ForegroundColor Green
kubectl apply -f k8s/postgres-pvc.yaml

Write-Host "Waiting for PVC to be ready..." -ForegroundColor Green
kubectl wait --for=condition=Available pvc/postgres-pvc --timeout=60s

Write-Host "Deploying PostgreSQL..." -ForegroundColor Green
kubectl apply -f k8s/postgres-deployment.yaml
kubectl apply -f k8s/postgres-service.yaml

Write-Host "Waiting for PostgreSQL to be ready..." -ForegroundColor Green
kubectl wait --for=condition=available --timeout=120s deployment/postgres-deployment

Write-Host "Deploying Web Application..." -ForegroundColor Green
kubectl apply -f k8s/web-deployment.yaml
kubectl apply -f k8s/web-service.yaml

Write-Host "Waiting for Web Application to be ready..." -ForegroundColor Green
kubectl wait --for=condition=available --timeout=120s deployment/web-deployment

Write-Host "Deploying HorizontalPodAutoscaler..." -ForegroundColor Green
kubectl apply -f k8s/web-hpa.yaml

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Deployment Complete!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
$minikubeIP = minikube ip
Write-Host "To access your application:" -ForegroundColor Yellow
Write-Host "  Web App URL: http://$minikubeIP:30080" -ForegroundColor White
Write-Host ""
Write-Host "To view services:" -ForegroundColor Yellow
Write-Host "  kubectl get services" -ForegroundColor White
Write-Host ""
Write-Host "To view pods:" -ForegroundColor Yellow
Write-Host "  kubectl get pods" -ForegroundColor White
Write-Host ""
Write-Host "To view HPA status:" -ForegroundColor Yellow
Write-Host "  kubectl get hpa" -ForegroundColor White
Write-Host ""
Write-Host "To access minikube dashboard:" -ForegroundColor Yellow
Write-Host "  minikube dashboard" -ForegroundColor White
Write-Host ""

