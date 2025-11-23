# Grafana Dashboard Setup Guide

This guide explains how to view performance test results in Grafana.

## Quick Access

1. **Open Grafana**: http://localhost:3001 (or your VPS IP:3001)
2. **Login**: 
   - Username: `admin`
   - Password: `admin` (or your configured password)
3. **Navigate to Dashboards**: Click on the menu (☰) → **Dashboards** → **Performance Tests**

## Available Dashboards

### 1. Go vs TypeScript Performance Comparison
**Location**: Dashboards → Performance Tests → Go vs TypeScript Performance Comparison

**Shows**:
- Request rate comparison (requests/second)
- Response time percentiles (P95, P99, Average)
- Error rates
- Import performance (records/second, duration)
- Worker pool job processing rates
- Total requests and errors
- Performance winner indicator

### 2. K6 Performance Test Dashboard
**Location**: Dashboards → Performance Tests → K6 Performance Test Dashboard

**Shows**:
- K6 load test metrics
- Request rates during load tests
- Response times under load
- Error rates
- Virtual users count

### 3. K6 Load Test Results
**Location**: Dashboards → Performance Tests → K6 Load Test Results

**Shows**:
- Detailed K6 test results
- Go vs TypeScript comparison during load tests

## Manual Dashboard Setup (If Needed)

If dashboards don't appear automatically, you can create them manually:

### Step 1: Verify Data Sources

1. Go to **Configuration** (⚙️) → **Data Sources**
2. Verify **Prometheus** is configured:
   - URL: `http://prometheus:9090`
   - Status: Should show "Data source is working"
3. Verify **PostgreSQL** is configured (if needed):
   - Host: `postgres:5432`
   - Database: `test_performance`
   - User: `test_perf_user`

### Step 2: Create Custom Dashboard

1. Click **+** → **Create Dashboard**
2. Click **Add visualization**
3. Select **Prometheus** as data source
4. Use these example queries:

#### Request Rate Comparison
```promql
rate(http_requests_total{job="go-app"}[1m])
rate(http_requests_total{job="ts-app"}[1m])
```

#### Response Time P95
```promql
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket{job="go-app"}[5m]))
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket{job="ts-app"}[5m]))
```

#### Import Performance
```promql
rate(import_records_total{job="go-app"}[1m])
rate(import_records_total{job="ts-app"}[1m])
```

## Running Performance Tests and Viewing Results

### Step 1: Generate Test Data

```bash
# Generate multiple datasets
./generate_data -multi
```

### Step 2: Run Performance Test

**Option A: Via API**
```bash
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'
```

**Option B: Via Script**
```bash
./k6/run-test.sh both
```

**Option C: With Specific Dataset**
```bash
./scripts/run-test-with-data.sh large both
```

### Step 3: View Results in Grafana

1. **Open Grafana**: http://localhost:3001
2. **Go to Dashboard**: Performance Tests → Go vs TypeScript Performance Comparison
3. **Adjust Time Range**: 
   - Click time picker (top right)
   - Select "Last 15 minutes" or custom range
4. **Refresh**: Dashboard auto-refreshes every 10 seconds

## Key Metrics to Compare

### 1. Request Throughput
- **Metric**: `rate(http_requests_total[1m])`
- **What it shows**: How many requests each app handles per second
- **Winner**: Higher is better

### 2. Response Time (P95)
- **Metric**: `histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))`
- **What it shows**: 95% of requests complete within this time
- **Winner**: Lower is better

### 3. Average Response Time
- **Metric**: `rate(http_request_duration_seconds_sum[1m]) / rate(http_request_duration_seconds_count[1m])`
- **What it shows**: Average time to process requests
- **Winner**: Lower is better

### 4. Error Rate
- **Metric**: `rate(http_requests_total{status=~"5.."}[1m]) / rate(http_requests_total[1m]) * 100`
- **What it shows**: Percentage of failed requests
- **Winner**: Lower is better

### 5. Import Performance
- **Metric**: `rate(import_records_total[1m])`
- **What it shows**: Records imported per second
- **Winner**: Higher is better

### 6. Import Duration
- **Metric**: `histogram_quantile(0.95, rate(import_duration_seconds_bucket[5m]))`
- **What it shows**: Time to complete import operations
- **Winner**: Lower is better

## Custom Queries for Analysis

### Compare Total Requests
```promql
sum(increase(http_requests_total{job="go-app"}[1h]))
sum(increase(http_requests_total{job="ts-app"}[1h]))
```

### Compare Success Rates
```promql
sum(rate(http_requests_total{job="go-app",status="200"}[1m])) / sum(rate(http_requests_total{job="go-app"}[1m])) * 100
sum(rate(http_requests_total{job="ts-app",status="200"}[1m])) / sum(rate(http_requests_total{job="ts-app"}[1m])) * 100
```

### Compare Import Speed by Entity
```promql
rate(import_records_total{job="go-app",entity_type="vehicle"}[1m])
rate(import_records_total{job="ts-app",entity_type="vehicle"}[1m])
```

### Worker Pool Efficiency
```promql
rate(worker_pool_jobs_total{job="go-app",status="success"}[1m])
rate(worker_pool_jobs_total{job="ts-app",status="success"}[1m])
```

## Troubleshooting

### Dashboards Not Appearing

1. **Check Prometheus Targets**:
   - Go to Prometheus: http://localhost:9091
   - Click **Status** → **Targets**
   - Verify both `go-app` and `ts-app` show as "UP"

2. **Check Metrics Endpoints**:
   ```bash
   # Go app
   curl http://localhost:8080/metrics | head -20
   
   # TypeScript app
   curl http://localhost:8081/metrics | head -20
   ```

3. **Restart Services**:
   ```bash
   docker compose restart prometheus grafana
   ```

### No Data in Dashboards

1. **Verify Time Range**: Make sure you're looking at the right time period
2. **Check if Tests Ran**: Verify performance tests actually executed
3. **Check Prometheus**: Query metrics directly in Prometheus UI
4. **Verify Scraping**: Check Prometheus targets are being scraped

### Metrics Not Updating

1. **Check Refresh Interval**: Dashboard should auto-refresh every 10s
2. **Verify Services Running**: `docker compose ps`
3. **Check Logs**: `docker compose logs prometheus`

## Best Practices

1. **Run Tests with Different Dataset Sizes**:
   - Small (100 records) - Baseline
   - Medium (500 records) - Normal load
   - Large (1000 records) - High load
   - XLarge (5000 records) - Stress test

2. **Compare Under Same Conditions**:
   - Use same dataset size
   - Run tests at similar times
   - Ensure same system resources

3. **Monitor Multiple Metrics**:
   - Don't just look at one metric
   - Consider response time, throughput, and error rate together

4. **Save Dashboard Snapshots**:
   - Click share icon → **Snapshot**
   - Save results for comparison

## Example Workflow

1. **Start Services**: `docker compose up -d`
2. **Generate Data**: `./generate_data -multi`
3. **Run Test**: `curl -X POST http://localhost:8082/run-test -H "Content-Type: application/json" -d '{"test_type": "both"}'`
4. **Open Grafana**: http://localhost:3001
5. **View Dashboard**: Performance Tests → Go vs TypeScript Performance Comparison
6. **Analyze Results**: Compare metrics side-by-side
7. **Export Results**: Take screenshots or export data

## Dashboard Features

- **Auto-refresh**: Updates every 10 seconds
- **Time range selector**: View last 15 minutes, 1 hour, 6 hours, etc.
- **Legend**: Click to show/hide specific metrics
- **Zoom**: Click and drag on graphs to zoom
- **Export**: Share or export dashboard data

