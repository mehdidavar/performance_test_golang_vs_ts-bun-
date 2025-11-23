# How to View Performance Test Results in Grafana

## ✅ What's Already Configured (No Code Changes Needed)

### Code Side (Already Done)
- ✅ Go app exposes `/metrics` endpoint with Prometheus metrics
- ✅ TypeScript app exposes `/metrics` endpoint with Prometheus metrics
- ✅ Prometheus is configured to scrape both apps every 10 seconds
- ✅ All metrics are being collected automatically

### Dashboard Side (Already Done)
- ✅ 3 Grafana dashboards are pre-configured and auto-loaded
- ✅ Prometheus datasource is pre-configured
- ✅ PostgreSQL datasource is pre-configured

## 🚀 Quick Start (3 Steps)

### Step 1: Run a Performance Test

```bash
# Option A: Via API (Easiest)
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'

# Option B: Via Script
./k6/run-test.sh both

# Option C: With specific dataset size
./scripts/run-test-with-data.sh medium both
```

### Step 2: Open Grafana

1. Open browser: **http://localhost:3001** (or your VPS IP:3001)
2. Login:
   - Username: `admin`
   - Password: `admin`

### Step 3: View Dashboard

1. Click menu (☰) → **Dashboards**
2. Click **Performance Tests** folder
3. Click **"Go vs TypeScript Performance Comparison"**

**That's it!** You'll see real-time performance comparison.

## 📊 Available Dashboards

### 1. Go vs TypeScript Performance Comparison ⭐ (Main Dashboard)
**Location**: Dashboards → Performance Tests → Go vs TypeScript Performance Comparison

**Shows**:
- Request rate comparison (requests/second)
- Response time percentiles (P95, P99, Average)
- Error rates
- Import performance metrics
- Worker pool efficiency
- Performance winner indicator

### 2. K6 Performance Test Dashboard
**Location**: Dashboards → Performance Tests → K6 Performance Test Dashboard

**Shows**: K6 load test metrics when running K6 tests

### 3. K6 Load Test Results
**Location**: Dashboards → Performance Tests → K6 Load Test Results

**Shows**: Detailed K6 test results and comparisons

## 📈 What Metrics You'll See

### Request Metrics
- **Request Rate**: How many requests per second each app handles
- **Response Time**: How fast each app responds (P50, P95, P99, Average)
- **Error Rate**: Percentage of failed requests

### Import Metrics
- **Import Rate**: Records imported per second
- **Import Duration**: How long import operations take
- **Import Errors**: Number of errors during import

### Worker Pool Metrics
- **Jobs Processed**: Jobs completed per second
- **Job Success/Error Rates**: Success vs error rates

## 🎯 How to Read the Results

### Example Dashboard View

```
Request Rate Graph:
├─ Go App: 150 req/s (green line)
└─ TypeScript App: 120 req/s (blue line)
→ Winner: Go App (higher is better)

Response Time P95:
├─ Go App: 45ms (green line)
└─ TypeScript App: 62ms (blue line)
→ Winner: Go App (lower is better)
```

### Performance Winner Panel

The dashboard automatically shows which app is faster based on average response time.

## 🔧 Manual Steps (If Dashboards Don't Appear)

### Option 1: Restart Grafana

```bash
docker compose restart grafana
```

Wait 30 seconds, then refresh Grafana in your browser.

### Option 2: Verify Data Sources

1. In Grafana, go to **Configuration** (⚙️) → **Data Sources**
2. Check **Prometheus**:
   - URL should be: `http://prometheus:9090`
   - Click **Save & Test** - should show "Data source is working"
3. If not working, check Prometheus is running:
   ```bash
   docker compose ps prometheus
   ```

### Option 3: Check Prometheus Targets

1. Open Prometheus: http://localhost:9091
2. Go to **Status** → **Targets**
3. Verify both targets show as **UP**:
   - `go-app` (http://app:8080/metrics)
   - `ts-app` (http://ts-app:8080/metrics)

### Option 4: Manual Dashboard Import

If dashboards don't appear automatically:

1. In Grafana, go to **Dashboards** → **Import**
2. Upload JSON files from:
   - `docker/grafana/provisioning/dashboards/app-performance-comparison.json`
   - `docker/grafana/provisioning/dashboards/k6-performance.json`
   - `docker/grafana/provisioning/dashboards/k6-load-test-results.json`

## 🧪 Testing the Setup

### Test 1: Verify Metrics Endpoints

```bash
# Go app metrics
curl http://localhost:8080/metrics | head -20

# TypeScript app metrics
curl http://localhost:8081/metrics | head -20
```

You should see Prometheus-formatted metrics.

### Test 2: Verify Prometheus Scraping

1. Open: http://localhost:9091
2. Go to **Status** → **Targets**
3. Both `go-app` and `ts-app` should show:
   - State: **UP**
   - Last Scrape: Recent timestamp
   - Health: **up**

### Test 3: Query Metrics in Prometheus

In Prometheus UI (http://localhost:9091), try these queries:

```promql
# Check if metrics exist
http_requests_total

# Compare request rates
rate(http_requests_total{job="go-app"}[1m])
rate(http_requests_total{job="ts-app"}[1m])
```

### Test 4: Generate Some Traffic

```bash
# Make some requests to generate metrics
for i in {1..10}; do
  curl http://localhost:8080/health
  curl http://localhost:8081/health
  sleep 1
done
```

Then check Grafana - you should see data appearing.

## 📝 Complete Workflow Example

```bash
# 1. Ensure services are running
docker compose ps

# 2. Generate test data
./generate_data -multi

# 3. Run performance test
curl -X POST http://localhost:8082/run-test \
  -H "Content-Type: application/json" \
  -d '{"test_type": "both"}'

# 4. Wait 10-20 seconds for metrics to populate

# 5. Open Grafana
open http://localhost:3001
# Or manually: http://localhost:3001

# 6. Navigate to dashboard
# Menu → Dashboards → Performance Tests → Go vs TypeScript Performance Comparison

# 7. Set time range to "Last 15 minutes" or "Last 1 hour"

# 8. View and compare results!
```

## 🎨 Dashboard Features

- **Auto-refresh**: Updates every 10 seconds
- **Time range selector**: View different time periods
- **Interactive graphs**: Click legend to show/hide metrics
- **Zoom**: Click and drag on graphs
- **Export**: Share or export dashboard data
- **Comparison**: Side-by-side Go vs TypeScript metrics

## 💡 Pro Tips

1. **Run tests with different dataset sizes** to see how performance scales
2. **Compare during same time period** for fair comparison
3. **Look at multiple metrics** - don't just focus on one
4. **Export snapshots** to save results for documentation
5. **Adjust time range** to focus on specific test periods

## ❓ Common Questions

**Q: Why don't I see any data?**
A: Make sure you've run a performance test and set the time range correctly.

**Q: How do I know which app is better?**
A: Look at the "Performance Winner" panel and compare response times - lower is better.

**Q: Can I customize the dashboards?**
A: Yes! Click the edit icon (pencil) on any panel to modify queries or visualization.

**Q: How long does data persist?**
A: Prometheus retains data for 30 days (configured in docker-compose.yml).

## 📚 Additional Resources

- **Detailed Setup**: See [GRAFANA_SETUP.md](GRAFANA_SETUP.md)
- **Metrics Documentation**: See [PROMETHEUS_METRICS.md](PROMETHEUS_METRICS.md)
- **Performance Testing**: See [PERFORMANCE_TESTING.md](PERFORMANCE_TESTING.md)

