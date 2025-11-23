# Quick Start: View Performance Results in Grafana

## Step-by-Step Guide

### 1. Access Grafana

Open your browser and go to:
- **Local**: http://localhost:3001
- **VPS**: http://your-vps-ip:3001

### 2. Login

- **Username**: `admin`
- **Password**: `admin` (or your configured password from `.env`)

### 3. View Dashboards

After login, you'll see the dashboards automatically loaded:

**Option A: Via Menu**
1. Click the menu icon (☰) in the top left
2. Go to **Dashboards** → **Performance Tests**
3. Select a dashboard:
   - **Go vs TypeScript Performance Comparison** ← Main dashboard
   - **K6 Performance Test Dashboard**
   - **K6 Load Test Results**

**Option B: Direct URL**
- Go vs TypeScript: http://localhost:3001/d/go-vs-typescript-performance-comparison
- K6 Dashboard: http://localhost:3001/d/k6-performance-test-dashboard

### 4. Run a Performance Test

Before viewing results, run a test:

```bash
# Option 1: Via API
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'

# Option 2: Via Script
./k6/run-test.sh both

# Option 3: With specific dataset
./scripts/run-test-with-data.sh medium both
```

### 5. View Results

1. **Go to Dashboard**: Performance Tests → Go vs TypeScript Performance Comparison
2. **Set Time Range**: 
   - Click time picker (top right, e.g., "Last 15 minutes")
   - Select time range that includes when you ran the test
3. **Auto-refresh**: Dashboard refreshes every 10 seconds automatically
4. **Compare Metrics**: 
   - Green lines = Go App
   - Blue lines = TypeScript App
   - Lower response times = Better performance

## What You'll See

### Main Comparison Dashboard Shows:

1. **Request Rate** - How many requests each app handles per second
2. **Response Time (P95/P99)** - 95% and 99% of requests complete within this time
3. **Average Response Time** - Average time to process requests
4. **Error Rate** - Percentage of failed requests
5. **Import Performance** - Records imported per second
6. **Import Duration** - How long imports take
7. **Worker Pool Jobs** - Job processing rates
8. **Performance Winner** - Which app is faster (automatically calculated)

## Key Metrics to Look For

### 🏆 Performance Indicators

- **Lower Response Time** = Faster app
- **Higher Request Rate** = More throughput
- **Lower Error Rate** = More reliable
- **Higher Import Rate** = Faster data processing

### Example: Reading the Dashboard

If you see:
- Go App P95: 50ms
- TypeScript App P95: 75ms
- **Winner**: Go App (lower is better for response time)

## Troubleshooting

### No Data Showing?

1. **Check Time Range**: Make sure you're looking at the right time period
2. **Verify Services**: 
   ```bash
   docker compose ps
   # Should show all services as "Up"
   ```
3. **Check Metrics Endpoints**:
   ```bash
   curl http://localhost:8080/metrics | head -5
   curl http://localhost:8081/metrics | head -5
   ```
4. **Verify Prometheus Scraping**:
   - Go to http://localhost:9091
   - Click **Status** → **Targets**
   - Both `go-app` and `ts-app` should show as "UP"

### Dashboard Not Appearing?

1. **Restart Grafana**:
   ```bash
   docker compose restart grafana
   ```
2. **Check Logs**:
   ```bash
   docker compose logs grafana | grep -i dashboard
   ```
3. **Manual Import** (if needed):
   - Go to Dashboards → Import
   - Upload the JSON files from `docker/grafana/provisioning/dashboards/`

## Quick Test Workflow

```bash
# 1. Start services (if not running)
docker compose up -d

# 2. Generate test data
./generate_data -multi

# 3. Run performance test
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'

# 4. Open Grafana
open http://localhost:3001

# 5. View dashboard
# Navigate to: Dashboards → Performance Tests → Go vs TypeScript Performance Comparison
```

## Tips

- **Zoom**: Click and drag on graphs to zoom into specific time ranges
- **Hide/Show**: Click legend items to hide/show specific metrics
- **Export**: Click share icon to export or snapshot dashboard
- **Refresh**: Dashboard auto-refreshes, or click refresh button
- **Time Range**: Adjust time range to see historical data

## Next Steps

After viewing results:
1. Compare metrics side-by-side
2. Identify which app performs better for your use case
3. Run tests with different dataset sizes
4. Export results for documentation
5. Create custom dashboards if needed

