#!/bin/bash

# Kubernetes Minikube Setup Script
# This script helps set up minikube and deploy the application

set -e

echo "=========================================="
echo "Kubernetes Minikube Setup Script"
echo "=========================================="

# Check if minikube is installed
if ! command -v minikube &> /dev/null; then
    echo "Minikube is not installed. Please install it first."
    echo "Visit: https://minikube.sigs.k8s.io/docs/start/"
    exit 1
fi

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo "kubectl is not installed. Please install it first."
    exit 1
fi

# Check if docker is installed
if ! command -v docker &> /dev/null; then
    echo "Docker is not installed. Please install it first."
    exit 1
fi

echo "Starting minikube..."
minikube start

echo "Setting up Docker environment for minikube..."
eval $(minikube docker-env)

echo "Building Docker image for web application..."
docker build -t web-app:latest .

echo "Deploying PostgreSQL Persistent Volume Claim..."
kubectl apply -f k8s/postgres-pvc.yaml

echo "Waiting for PVC to be ready..."
kubectl wait --for=condition=Available pvc/postgres-pvc --timeout=60s

echo "Deploying PostgreSQL..."
kubectl apply -f k8s/postgres-deployment.yaml
kubectl apply -f k8s/postgres-service.yaml

echo "Waiting for PostgreSQL to be ready..."
kubectl wait --for=condition=available --timeout=120s deployment/postgres-deployment

echo "Deploying Web Application..."
kubectl apply -f k8s/web-deployment.yaml
kubectl apply -f k8s/web-service.yaml

echo "Waiting for Web Application to be ready..."
kubectl wait --for=condition=available --timeout=120s deployment/web-deployment

echo "Deploying HorizontalPodAutoscaler..."
kubectl apply -f k8s/web-hpa.yaml

echo "=========================================="
echo "Deployment Complete!"
echo "=========================================="
echo ""
echo "To access your application:"
echo "  Web App URL: http://$(minikube ip):30080"
echo ""
echo "To view services:"
echo "  kubectl get services"
echo ""
echo "To view pods:"
echo "  kubectl get pods"
echo ""
echo "To view HPA status:"
echo "  kubectl get hpa"
echo ""
echo "To access minikube dashboard:"
echo "  minikube dashboard"
echo ""
echo "To set up ngrok tunnels, run:"
echo "  ngrok http $(minikube ip):30080"
echo "  ngrok http $(minikube ip):8001"
echo ""

