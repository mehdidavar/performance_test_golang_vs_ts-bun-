#!/bin/bash

# Quick macOS Setup Script
# This script sets up the project on macOS (assumes Docker is already installed)

set -e

echo "=========================================="
echo "Test Performance Project - macOS Setup"
echo "=========================================="
echo ""

# Check if Docker is installed
echo "[1/5] Checking Docker installation..."
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker Desktop for Mac first."
    echo "   Download from: https://www.docker.com/products/docker-desktop"
    exit 1
fi

if ! docker info &> /dev/null; then
    echo "❌ Docker is not running. Please start Docker Desktop and try again."
    exit 1
fi
echo "✓ Docker is installed and running"

# Check if Docker Compose is available
echo "[2/5] Checking Docker Compose..."
if ! docker compose version &> /dev/null && ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not available. Please install Docker Desktop which includes Docker Compose."
    exit 1
fi
echo "✓ Docker Compose is available"

# Get project directory
echo "[3/5] Locating project directory..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR"
cd "$PROJECT_DIR"
echo "✓ Project directory: $PROJECT_DIR"

# Set permissions
echo "[4/5] Setting permissions..."
chmod +x scripts/*.sh 2>/dev/null || true
chmod +x k6/run-test.sh 2>/dev/null || true
chmod +x generate_data 2>/dev/null || true
echo "✓ Permissions set"

# Build and start services
echo "[5/5] Building and starting services..."
echo ""
echo "This may take a few minutes on first run..."
echo ""

# Build Docker images
docker compose build

# Start services
docker compose up -d

# Wait a moment for services to start
echo ""
echo "Waiting for services to initialize..."
sleep 5

# Check service status
echo ""
echo "Checking service status..."
docker compose ps

echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "Services are starting. Wait a few moments, then check:"
echo "  docker compose ps"
echo ""
echo "Access services at:"
echo "  - Go App:        http://localhost:8080"
echo "  - TypeScript App: http://localhost:8081"
echo "  - K6 Runner:     http://localhost:8082"
echo "  - Prometheus:    http://localhost:9091"
echo "  - Grafana:       http://localhost:3001"
echo ""
echo "Grafana default credentials:"
echo "  Username: admin"
echo "  Password: admin (change in .env file)"
echo ""
echo "Next steps:"
echo "  1. Generate test data:"
echo "     cd $PROJECT_DIR"
echo "     go build -o generate_data main.go"
echo "     ./generate_data -multi"
echo ""
echo "  2. Check service status:"
echo "     docker compose ps"
echo ""
echo "  3. View logs:"
echo "     docker compose logs -f"
echo ""
echo "  4. Run performance test:"
echo "     curl -X POST http://localhost:8082/run-test \\"
echo "       -H \"Content-Type: application/json\" \\"
echo "       -d '{\"test_type\": \"both\"}'"
echo ""
echo "  5. Stop services:"
echo "     docker compose down"
echo ""
echo "See README.md for more information."

