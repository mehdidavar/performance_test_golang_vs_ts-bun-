# Performance Testing Guide

This guide explains how to run performance tests comparing the Go and TypeScript applications using K6, Prometheus, and Grafana.

## Quick Start

### 1. Start All Services

```bash
docker compose up -d
```

This starts:
- PostgreSQL (port 5433)
- Prometheus (port 9091) 
- Grafana (port 3001)
- Go App (port 8080)
- TypeScript App (port 8081)
- K6 Runner API (port 8082)

### 2. Run Performance Test

**Option A: Via API (Recommended)**
```bash
# Trigger comparison test
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'

# Or test individual apps
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "go"}'

curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "ts"}'
```

**Option B: Direct Script**
```bash
# Test both apps (comparison)
./k6/run-test.sh both

# Test Go app only
./k6/run-test.sh go

# Test TypeScript app only
./k6/run-test.sh ts
```

**Option C: Docker Compose**
```bash
docker compose run --rm k6 run \
  --out prometheus=namespace=k6,serverUrl=http://prometheus:9090/api/v1/ingest/prometheus \
  /scripts/test-both-apps.js
```

### 3. View Results

#### Grafana Dashboard
1. Open http://localhost:3001
2. Login: `admin` / `admin` (default)
3. Navigate to: **Dashboards → Performance Tests → K6 Performance Test Dashboard**

The dashboard shows:
- Request rate (requests/second)
- Response time (avg, P95, P99)
- Error rate
- Active virtual users
- Go vs TypeScript comparison
- Total requests and success rate

#### Prometheus
1. Open http://localhost:9091
2. Try these queries:
   - `rate(k6_http_reqs_total[1m])` - Request rate
   - `k6_http_req_duration{quantile="0.95"}` - P95 response time
   - `rate(k6_http_req_failed_total[1m])` - Error rate
   - `k6_vus` - Active virtual users

## Test Configuration

### Load Pattern
- **Ramp-up**: 30s to 10 users → 1m to 50 users → 2m to 100 users
- **Sustain**: 2 minutes at 100 concurrent users
- **Ramp-down**: 1m to 50 users → 30s to 0 users
- **Total Duration**: ~5 minutes

### Thresholds
- 95% of requests must complete in < 500ms
- 99% of requests must complete in < 1000ms
- Error rate must be < 1%

### Endpoints Tested
- `GET /health` - Health check endpoint
- `GET /stats` - Statistics endpoint

## Metrics Collected

- **Request Rate**: Requests per second
- **Response Time**: Average, median, P95, P99
- **Error Rate**: Percentage of failed requests
- **Virtual Users**: Active concurrent users
- **Data Transferred**: Total bytes sent/received
- **Total Requests**: Cumulative request count

## VPS Deployment

### Prerequisites
- Docker and Docker Compose installed
- Ports available: 5433, 8080, 8081, 8082, 9091, 3001

### Deployment Steps

1. **Clone/Upload project to VPS**
```bash
git clone <repo> /opt/test_performance
cd /opt/test_performance
```

2. **Configure environment variables** (optional)
```bash
cp .env.example .env
# Edit .env with your settings
```

3. **Start services**
```bash
docker compose up -d
```

4. **Verify services are running**
```bash
docker compose ps
```

5. **Run performance test**
```bash
# Via API
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'

# Or via script
./k6/run-test.sh both
```

6. **Access dashboards**
- Grafana: `http://your-vps-ip:3001`
- Prometheus: `http://your-vps-ip:9091`

### Firewall Configuration

If using a firewall, open these ports:
```bash
# UFW example
sudo ufw allow 5433/tcp  # PostgreSQL
sudo ufw allow 8080/tcp  # Go App
sudo ufw allow 8081/tcp  # TypeScript App
sudo ufw allow 8082/tcp  # K6 Runner API
sudo ufw allow 9091/tcp  # Prometheus
sudo ufw allow 3001/tcp # Grafana
```

## Customization

### Modify Load Pattern

Edit `k6/scripts/test-*.js` files:

```javascript
export const options = {
  stages: [
    { duration: '1m', target: 50 },   // Customize stages
    { duration: '3m', target: 100 },
    { duration: '1m', target: 0 },
  ],
  // ...
};
```

### Change Thresholds

```javascript
thresholds: {
  http_req_duration: ['p(95)<300', 'p(99)<500'], // Stricter thresholds
  http_req_failed: ['rate<0.005'],               // Lower error rate
},
```

### Add More Endpoints

Edit the test scripts to include additional endpoints:

```javascript
// Test import endpoint
res = http.post(`${BASE_URL}/run`, null, { tags: { app: 'go' } });
```

## Troubleshooting

### K6 test fails to connect
- Ensure both apps are running: `docker compose ps`
- Check app health: `curl http://localhost:8080/health`

### No metrics in Grafana
- Verify Prometheus is receiving metrics: http://localhost:9091
- Check K6 logs: `docker compose logs k6`
- Ensure remote write is enabled in Prometheus

### High error rates
- Check app logs: `docker compose logs app ts-app`
- Verify database connection
- Check resource usage: `docker stats`

## Performance Comparison

The dashboard automatically compares:
- Average response times
- P95/P99 percentiles
- Error rates
- Request throughput

The winner is determined by:
- Lower average response time
- Lower P95/P99 percentiles
- Lower error rate
- Higher throughput

