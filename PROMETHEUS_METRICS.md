# Prometheus Metrics Configuration

Both Go and TypeScript applications now expose Prometheus metrics for monitoring and performance comparison.

## Metrics Endpoints

### Go Application
- **Metrics Endpoint**: `http://localhost:8080/metrics`
- **Scraped by Prometheus**: Every 10 seconds

### TypeScript Application
- **Metrics Endpoint**: `http://localhost:8081/metrics`
- **Scraped by Prometheus**: Every 10 seconds

## Available Metrics

### HTTP Metrics
- `http_requests_total` - Total number of HTTP requests (labeled by method, endpoint, status)
- `http_request_duration_seconds` - HTTP request duration histogram (labeled by method, endpoint)

### Import Metrics
- `import_duration_seconds` - Data import operation duration
- `import_records_total` - Total records imported (labeled by entity_type: vehicle, seller, lead, deal)
- `import_errors_total` - Total number of import errors

### Worker Pool Metrics
- `worker_pool_jobs_total` - Total jobs processed (labeled by job_type, status)
- `worker_pool_jobs_in_queue` - Current jobs in queue (labeled by job_type)

### Database Metrics (Available for future use)
- `database_operations_total` - Total database operations
- `database_operation_duration_seconds` - Database operation duration

## Prometheus Configuration

Prometheus is configured to scrape both applications:

```yaml
# Go application metrics
- job_name: 'go-app'
  static_configs:
    - targets: ['app:8080']
  metrics_path: '/metrics'
  scrape_interval: 10s

# TypeScript application metrics
- job_name: 'ts-app'
  static_configs:
    - targets: ['ts-app:8080']
  metrics_path: '/metrics'
  scrape_interval: 10s
```

## Viewing Metrics

### Prometheus UI
1. Open http://localhost:9091
2. Go to **Status → Targets** to verify both apps are being scraped
3. Use the query interface to explore metrics

### Example Queries

**Request rate (requests per second):**
```promql
rate(http_requests_total[1m])
```

**Average response time:**
```promql
rate(http_request_duration_seconds_sum[1m]) / rate(http_request_duration_seconds_count[1m])
```

**P95 response time:**
```promql
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))
```

**Import records per second:**
```promql
rate(import_records_total[1m])
```

**Compare Go vs TypeScript request rates:**
```promql
rate(http_requests_total{job="go-app"}[1m])
rate(http_requests_total{job="ts-app"}[1m])
```

**Compare Go vs TypeScript response times:**
```promql
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket{job="go-app"}[5m]))
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket{job="ts-app"}[5m]))
```

## Grafana Dashboards

You can create custom dashboards in Grafana using these metrics to compare:
- Request throughput (Go vs TypeScript)
- Response time percentiles (P50, P95, P99)
- Error rates
- Import performance
- Worker pool efficiency

## Testing Metrics

```bash
# Check Go app metrics
curl http://localhost:8080/metrics

# Check TypeScript app metrics
curl http://localhost:8081/metrics

# Verify Prometheus is scraping
curl http://localhost:9091/api/v1/targets
```

## Metrics Labels

All metrics include labels for filtering and comparison:
- `method` - HTTP method (GET, POST)
- `endpoint` - API endpoint (/health, /stats, /run)
- `status` - HTTP status code (200, 500, etc.)
- `job_type` - Worker job type (vehicle, seller, lead, deal)
- `entity_type` - Entity type for imports
- `job` - Prometheus job name (go-app, ts-app)

This allows you to compare performance between Go and TypeScript applications directly in Prometheus and Grafana.

