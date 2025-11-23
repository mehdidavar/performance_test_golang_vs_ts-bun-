# VPS Deployment Guide

Complete guide to deploy and run the test performance project on a VPS.

## Prerequisites

### System Requirements
- **OS**: Ubuntu 20.04+ / Debian 11+ / CentOS 8+ (or any Linux with Docker support)
- **RAM**: Minimum 2GB (4GB+ recommended for large datasets)
- **CPU**: 2+ cores recommended
- **Disk**: 10GB+ free space
- **Network**: Public IP address

### Required Software
- Docker (20.10+)
- Docker Compose (2.0+)
- Git (optional, for cloning)

## Step 1: Prepare Your VPS

### Connect to Your VPS

```bash
ssh root@your-vps-ip
# or
ssh username@your-vps-ip
```

### Update System

```bash
# Ubuntu/Debian
sudo apt update && sudo apt upgrade -y

# CentOS/RHEL
sudo yum update -y
```

### Install Docker

**Ubuntu/Debian:**
```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Add user to docker group (if not root)
sudo usermod -aG docker $USER
newgrp docker
```

**CentOS/RHEL:**
```bash
# Install Docker
sudo yum install -y yum-utils
sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
sudo yum install -y docker-ce docker-ce-cli containerd.io
sudo systemctl start docker
sudo systemctl enable docker

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

**Verify Installation:**
```bash
docker --version
docker-compose --version
```

## Step 2: Upload Project to VPS

### Option A: Using Git (Recommended)

```bash
# Clone the repository
cd /opt
sudo git clone <your-repo-url> test_performance
cd test_performance
```

### Option B: Using SCP (from your local machine)

```bash
# From your local machine
scp -r /path/to/test_performance root@your-vps-ip:/opt/
```

### Option C: Using rsync (from your local machine)

```bash
# From your local machine
rsync -avz /path/to/test_performance root@your-vps-ip:/opt/
```

### Option D: Manual Upload

1. Create a zip file of the project on your local machine
2. Upload via SFTP/FTP client
3. Extract on VPS:
```bash
cd /opt
unzip test_performance.zip
cd test_performance
```

## Step 3: Configure Environment

### Create Environment File

```bash
cd /opt/test_performance
cp .env.example .env  # If you have one, or create manually
nano .env
```

**Example `.env` file:**
```env
# PostgreSQL Configuration
POSTGRES_USER=test_perf_user
POSTGRES_PASSWORD=your_secure_password_here
POSTGRES_DB=test_performance
POSTGRES_PORT=5433

# Prometheus Configuration
PROMETHEUS_PORT=9091

# Grafana Configuration
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=your_grafana_password_here
GRAFANA_PORT=3001

# Application Ports
APP_PORT=8080
TS_APP_PORT=8081
K6_RUNNER_PORT=8082

# Worker Configuration
WORKERS=10
```

**Important**: Change default passwords!

### Set Permissions

```bash
chmod +x scripts/*.sh
chmod +x k6/run-test.sh
```

## Step 4: Configure Firewall

### UFW (Ubuntu/Debian)

```bash
# Install UFW if not installed
sudo apt install ufw -y

# Allow SSH (important - do this first!)
sudo ufw allow 22/tcp

# Allow application ports
sudo ufw allow 5433/tcp   # PostgreSQL (optional, can be internal only)
sudo ufw allow 8080/tcp   # Go App
sudo ufw allow 8081/tcp   # TypeScript App
sudo ufw allow 8082/tcp   # K6 Runner API
sudo ufw allow 9091/tcp   # Prometheus
sudo ufw allow 3001/tcp   # Grafana

# Enable firewall
sudo ufw enable
sudo ufw status
```

### firewalld (CentOS/RHEL)

```bash
# Allow ports
sudo firewall-cmd --permanent --add-port=8080/tcp
sudo firewall-cmd --permanent --add-port=8081/tcp
sudo firewall-cmd --permanent --add-port=8082/tcp
sudo firewall-cmd --permanent --add-port=9091/tcp
sudo firewall-cmd --permanent --add-port=3001/tcp
sudo firewall-cmd --reload
```

### iptables (Alternative)

```bash
sudo iptables -A INPUT -p tcp --dport 8080 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 8081 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 8082 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 9091 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 3001 -j ACCEPT
sudo iptables-save
```

## Step 5: Build and Start Services

### Build Docker Images

```bash
cd /opt/test_performance
docker compose build
```

### Start All Services

```bash
docker compose up -d
```

### Verify Services are Running

```bash
docker compose ps
```

You should see all services running:
- postgres
- prometheus
- grafana
- app (Go)
- ts-app (TypeScript)
- k6-runner

### Check Logs

```bash
# All services
docker compose logs -f

# Specific service
docker compose logs -f app
docker compose logs -f ts-app
```

## Step 6: Generate Test Data

### Generate All Test Datasets

```bash
cd /opt/test_performance

# Build the generator
go build -o generate_data main.go

# Generate all datasets (small, medium, large, xlarge, xxlarge)
./generate_data -multi

# Or use the script
./scripts/generate-test-data.sh
```

This will create multiple JSON files in the `data/` directory.

## Step 7: Test the Setup

### Check Health Endpoints

```bash
# Go App
curl http://localhost:8080/health

# TypeScript App
curl http://localhost:8081/health

# K6 Runner API
curl http://localhost:8082/health
```

### Import Data

```bash
# Import data using Go app
curl -X POST http://localhost:8080/run

# Or TypeScript app
curl -X POST http://localhost:8081/run
```

### Check Stats

```bash
curl http://localhost:8080/stats
curl http://localhost:8081/stats
```

## Step 8: Access Services

### From Your Local Machine

Replace `your-vps-ip` with your actual VPS IP address:

- **Go App**: http://your-vps-ip:8080
- **TypeScript App**: http://your-vps-ip:8081
- **K6 Runner API**: http://your-vps-ip:8082
- **Prometheus**: http://your-vps-ip:9091
- **Grafana**: http://your-vps-ip:3001

### Grafana Login

- Username: `admin` (or from .env)
- Password: Your Grafana password from .env

## Step 9: Run Performance Tests

### Via API

```bash
# Test both apps
curl -X POST http://your-vps-ip:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'

# Test Go app only
curl -X POST http://your-vps-ip:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "go"}'

# Test TypeScript app only
curl -X POST http://your-vps-ip:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "ts"}'
```

### Via Script

```bash
# Test with specific dataset size
./scripts/run-test-with-data.sh medium both
```

### View Results

1. Open Grafana: http://your-vps-ip:3001
2. Navigate to: **Dashboards → Performance Tests → K6 Performance Test Dashboard**
3. View real-time metrics and comparisons

## Step 10: Useful Commands

### Service Management

```bash
# Start services
docker compose up -d

# Stop services
docker compose down

# Restart services
docker compose restart

# View logs
docker compose logs -f

# View specific service logs
docker compose logs -f app
docker compose logs -f ts-app

# Rebuild and restart
docker compose up -d --build
```

### Database Management

```bash
# Connect to PostgreSQL
docker compose exec postgres psql -U test_perf_user -d test_performance

# Clear all data
docker compose exec postgres psql -U test_perf_user -d test_performance -c "TRUNCATE vehicles, sellers, leads, deals CASCADE;"

# Backup database
docker compose exec postgres pg_dump -U test_perf_user test_performance > backup.sql

# Restore database
docker compose exec -T postgres psql -U test_perf_user test_performance < backup.sql
```

### Resource Monitoring

```bash
# Check container resource usage
docker stats

# Check disk usage
df -h
docker system df

# Check memory usage
free -h
```

## Step 11: Security Considerations

### 1. Change Default Passwords

Update `.env` file with strong passwords:
- PostgreSQL password
- Grafana admin password

### 2. Restrict Database Access

PostgreSQL is exposed on port 5433. Consider:
- Removing port mapping (only internal access)
- Using firewall rules to restrict access
- Using strong passwords

### 3. Use Reverse Proxy (Optional but Recommended)

Install Nginx as reverse proxy:

```bash
sudo apt install nginx -y
```

Create `/etc/nginx/sites-available/test_performance`:

```nginx
server {
    listen 80;
    server_name your-domain.com;

    location /grafana/ {
        proxy_pass http://localhost:3001/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }

    location /prometheus/ {
        proxy_pass http://localhost:9091/;
        proxy_set_header Host $host;
    }

    location /app/ {
        proxy_pass http://localhost:8080/;
        proxy_set_header Host $host;
    }

    location /ts-app/ {
        proxy_pass http://localhost:8081/;
        proxy_set_header Host $host;
    }
}
```

Enable and restart:
```bash
sudo ln -s /etc/nginx/sites-available/test_performance /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

### 4. SSL/HTTPS (Recommended)

Use Let's Encrypt with Certbot:

```bash
sudo apt install certbot python3-certbot-nginx -y
sudo certbot --nginx -d your-domain.com
```

## Step 12: Troubleshooting

### Services Won't Start

```bash
# Check logs
docker compose logs

# Check if ports are in use
sudo netstat -tulpn | grep -E '8080|8081|8082|9091|3001'

# Check Docker status
sudo systemctl status docker
```

### Out of Memory

```bash
# Check memory
free -h

# Reduce worker count in .env
WORKERS=5

# Restart services
docker compose restart
```

### Database Connection Issues

```bash
# Check PostgreSQL logs
docker compose logs postgres

# Test connection
docker compose exec postgres psql -U test_perf_user -d test_performance -c "SELECT 1;"
```

### Can't Access from Browser

1. Check firewall rules
2. Verify ports are open: `sudo ufw status`
3. Check if services are running: `docker compose ps`
4. Test locally first: `curl http://localhost:8080/health`

### Performance Issues

```bash
# Monitor resource usage
docker stats

# Check disk I/O
iostat -x 1

# Check network
iftop
```

## Step 13: Maintenance

### Regular Updates

```bash
# Update Docker images
docker compose pull
docker compose up -d

# Clean up unused images
docker system prune -a
```

### Backup Strategy

```bash
# Create backup script
cat > /opt/test_performance/backup.sh << 'EOF'
#!/bin/bash
BACKUP_DIR="/opt/backups/test_performance"
mkdir -p $BACKUP_DIR
DATE=$(date +%Y%m%d_%H%M%S)

# Backup database
docker compose exec -T postgres pg_dump -U test_perf_user test_performance > $BACKUP_DIR/db_$DATE.sql

# Backup data files
tar -czf $BACKUP_DIR/data_$DATE.tar.gz data/

# Keep only last 7 days
find $BACKUP_DIR -type f -mtime +7 -delete
EOF

chmod +x /opt/test_performance/backup.sh

# Add to crontab (daily at 2 AM)
crontab -e
# Add: 0 2 * * * /opt/test_performance/backup.sh
```

## Quick Reference

### Essential Commands

```bash
# Start everything
cd /opt/test_performance && docker compose up -d

# Generate test data
./generate_data -multi

# Run performance test
curl -X POST http://localhost:8082/run-test -H "Content-Type: application/json" -d '{"test_type": "both"}'

# View logs
docker compose logs -f

# Stop everything
docker compose down
```

### Service URLs (replace with your VPS IP)

- Go App: http://your-vps-ip:8080
- TypeScript App: http://your-vps-ip:8081
- K6 Runner: http://your-vps-ip:8082
- Prometheus: http://your-vps-ip:9091
- Grafana: http://your-vps-ip:3001

## Support

If you encounter issues:
1. Check logs: `docker compose logs`
2. Verify services: `docker compose ps`
3. Check firewall: `sudo ufw status`
4. Review this guide's troubleshooting section

