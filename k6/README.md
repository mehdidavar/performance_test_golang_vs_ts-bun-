# K6 Performance Testing

This directory contains K6 performance test scripts for comparing Go and TypeScript applications.

## Test Scripts

- `test-go-app.js` - Tests only the Go application
- `test-ts-app.js` - Tests only the TypeScript application  
- `test-both-apps.js` - Tests both applications for comparison

## Running Tests

### Method 1: Direct Script Execution

```bash
# Test Go app only
./k6/run-test.sh go

# Test TypeScript app only
./k6/run-test.sh ts

# Test both apps (comparison)
./k6/run-test.sh both
```

### Method 2: Via API (Recommended)

```bash
# Start the K6 runner API
docker compose up -d k6-runner

# Trigger test via API
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'

# Available test types: "go", "ts", "both"
```

### Method 3: Direct Docker Compose

```bash
# Run comparison test
docker compose run --rm k6 run \
  --out prometheus=namespace=k6,serverUrl=http://prometheus:9090/api/v1/ingest/prometheus \
  /scripts/test-both-apps.js
```

## Viewing Results

### Grafana Dashboard

1. Open Grafana: http://localhost:3001
2. Login: admin/admin (default)
3. Navigate to: Dashboards → Performance Tests → K6 Performance Test Dashboard

### Prometheus

1. Open Prometheus: http://localhost:9091
2. Query examples:
   - `rate(k6_http_reqs_total[1m])` - Request rate
   - `k6_http_req_duration{quantile="0.95"}` - P95 response time
   - `rate(k6_http_req_failed_total[1m])` - Error rate

## Test Configuration

Tests are configured with:
- **Ramp-up**: 30s to 10 users, 1m to 50 users, 2m to 100 users
- **Sustain**: 2 minutes at 100 users
- **Ramp-down**: 1m to 50 users, 30s to 0 users
- **Thresholds**:
  - 95% of requests < 500ms
  - 99% of requests < 1000ms
  - Error rate < 1%

## Metrics Collected

- Request rate (requests/second)
- Response time (avg, p95, p99)
- Error rate
- Active virtual users
- Data transferred
- Total requests

## Customization

Edit the test scripts to modify:
- Load patterns (stages)
- Thresholds
- Test duration
- Endpoints tested

