#!/bin/bash

# Quick VPS Deployment Script
# This script automates the initial setup on a fresh VPS

set -e

echo "=========================================="
echo "Test Performance Project - VPS Setup"
echo "=========================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root or with sudo"
    exit 1
fi

# Step 1: Install Docker
echo "[1/6] Installing Docker..."
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    rm get-docker.sh
    echo "✓ Docker installed"
else
    echo "✓ Docker already installed"
fi

# Step 2: Install Docker Compose
echo "[2/6] Installing Docker Compose..."
if ! command -v docker-compose &> /dev/null; then
    curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
    echo "✓ Docker Compose installed"
else
    echo "✓ Docker Compose already installed"
fi

# Step 3: Configure Firewall
echo "[3/6] Configuring firewall..."
if command -v ufw &> /dev/null; then
    ufw allow 22/tcp
    ufw allow 8080/tcp
    ufw allow 8081/tcp
    ufw allow 8082/tcp
    ufw allow 9091/tcp
    ufw allow 3001/tcp
    echo "y" | ufw enable
    echo "✓ Firewall configured"
elif command -v firewall-cmd &> /dev/null; then
    firewall-cmd --permanent --add-port=8080/tcp
    firewall-cmd --permanent --add-port=8081/tcp
    firewall-cmd --permanent --add-port=8082/tcp
    firewall-cmd --permanent --add-port=9091/tcp
    firewall-cmd --permanent --add-port=3001/tcp
    firewall-cmd --reload
    echo "✓ Firewall configured"
else
    echo "⚠ No firewall detected. Please configure manually."
fi

# Step 4: Check if project exists
echo "[4/6] Checking project directory..."
PROJECT_DIR="/opt/test_performance"

if [ ! -d "$PROJECT_DIR" ]; then
    echo "⚠ Project directory not found at $PROJECT_DIR"
    echo "Please upload/clone the project first, then run this script again."
    exit 1
fi

cd "$PROJECT_DIR"
echo "✓ Project directory found"

# Step 5: Set permissions
echo "[5/6] Setting permissions..."
chmod +x scripts/*.sh 2>/dev/null || true
chmod +x k6/run-test.sh 2>/dev/null || true
echo "✓ Permissions set"

# Step 6: Build and start services
echo "[6/6] Building and starting services..."
docker compose build
docker compose up -d

echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "Services are starting. Wait a few moments, then check:"
echo "  docker compose ps"
echo ""
echo "Access services at:"
echo "  - Go App:        http://$(hostname -I | awk '{print $1}'):8080"
echo "  - TypeScript App: http://$(hostname -I | awk '{print $1}'):8081"
echo "  - K6 Runner:     http://$(hostname -I | awk '{print $1}'):8082"
echo "  - Prometheus:    http://$(hostname -I | awk '{print $1}'):9091"
echo "  - Grafana:       http://$(hostname -I | awk '{print $1}'):3001"
echo ""
echo "Next steps:"
echo "  1. Generate test data: cd $PROJECT_DIR && ./generate_data -multi"
echo "  2. Check service status: docker compose ps"
echo "  3. View logs: docker compose logs -f"
echo ""
echo "See VPS_DEPLOYMENT.md for detailed instructions."

