# Performance Report Generation

This document explains how to generate detailed performance reports with CPU and RAM monitoring for both Go and TypeScript applications.

## Overview

The report generation script runs performance tests on both applications **separately** and creates a comprehensive markdown report that includes:

- **Performance Metrics**: Total requests, failed requests, response times (avg, P95, P99)
- **Resource Usage**: CPU and RAM usage at all test states
- **State-by-State Analysis**: Resource usage during ramp-up, peak load, and ramp-down phases
- **Comparison**: Side-by-side comparison of both applications

## Quick Start

### Prerequisites

1. Ensure Docker services are running:
   ```bash
   docker compose up -d
   ```

2. Make sure both applications are running and healthy.

### Generate Report

**Option 1: Using Make (Recommended)**
```bash
make generate-report
```

**Option 2: Direct Script Execution**
```bash
./scripts/generate-performance-report.sh
```

## What the Report Includes

### 1. Executive Summary
- Test configuration
- Overall test duration
- Test methodology

### 2. Go Application Results
- **Performance Metrics**:
  - Total requests processed
  - Failed request rate
  - Average, P95, and P99 response times
  - Test duration

- **Resource Usage**:
  - Average CPU usage
  - Peak CPU usage
  - Average memory usage
  - Peak memory usage
  - Memory limit

- **Resource Usage by State**:
  - Ramp Up (0-20% of test): CPU and RAM
  - Ramp Up (20-40% of test): CPU and RAM
  - Peak Load (40-60% of test): CPU and RAM
  - Ramp Down (60-80% of test): CPU and RAM

### 3. TypeScript Application Results
- Same detailed metrics as Go application

### 4. Comparison Section
- Performance comparison table
- Resource usage comparison (average and peak)
- Winner identification for each metric

### 5. Detailed Resource Timeline
- Observations about resource usage patterns
- Key metrics summary

### 6. Recommendations
- Performance recommendations
- Resource efficiency insights
- Memory usage analysis

## Report Location

Reports are saved in the `reports/` directory with timestamped filenames:

```
reports/performance_report_YYYYMMDD_HHMMSS.md
```

Example:
```
reports/performance_report_20240115_143022.md
```

## Report Format

The report is generated in **Markdown format** (.md), which can be:
- Viewed in any text editor
- Rendered in GitHub/GitLab
- Converted to PDF or HTML using tools like Pandoc
- Shared as documentation

## How It Works

1. **Test Execution**: 
   - Runs K6 performance test on Go app (5 minutes)
   - Collects Docker stats every second during the test
   - Waits 30 seconds between tests
   - Runs K6 performance test on TypeScript app (5 minutes)
   - Collects Docker stats every second during the test

2. **Data Collection**:
   - K6 test results (requests, response times, errors)
   - Docker container stats (CPU, memory, network, disk I/O)
   - Resource usage by test state (ramp-up, peak, ramp-down)

3. **Report Generation**:
   - Parses all collected data
   - Calculates averages, peaks, and state-based metrics
   - Generates comprehensive markdown report
   - Saves to timestamped file

## Test Configuration

The script uses the following test configuration:
- **Load Test Tool**: K6
- **Test Duration**: ~5 minutes per application
- **Test Endpoint**: POST /run (data import endpoint)
- **Load Pattern**: Ramp up to 100 VUs over 5 stages
- **Resource Monitoring**: Docker stats collected every 1 second

## Viewing Reports

### Command Line
```bash
cat reports/performance_report_*.md
```

### In Browser (if you have a markdown viewer)
```bash
# macOS
open reports/performance_report_*.md

# Linux
xdg-open reports/performance_report_*.md
```

### Convert to PDF (optional)
If you have Pandoc installed:
```bash
pandoc reports/performance_report_*.md -o report.pdf
```

## Example Report Structure

```markdown
# Performance Test Report

## Executive Summary
...

## Test Results

### Go Application Results
| Metric | Value |
|--------|-------|
| Total Requests | 1234 |
| Average Response Time | 180.20ms |
| ...

#### Resource Usage (Go App)
| Resource | Average | Peak |
|----------|---------|------|
| CPU Usage | 45.23% | 78.50% |
| Memory Usage | 32.15% | 45.80% |

##### Resource Usage by Test State
| State | CPU Usage | Memory Usage |
|-------|-----------|--------------|
| Ramp Up (0-20%) | 25.30% | 28.50% |
| Peak Load (40-60%) | 65.40% | 42.30% |
| ...

### TypeScript Application Results
...

## Comparison
...
```

## Troubleshooting

### Issue: Script fails with "container not found"
**Solution**: Ensure Docker services are running:
```bash
docker compose up -d
```

### Issue: No resource stats collected
**Solution**: Make sure Docker stats API is accessible and containers are running.

### Issue: K6 test fails
**Solution**: Check that:
- Both apps are running and healthy
- Prometheus is accessible
- Network connectivity is working

## Notes

- The script takes approximately **10-12 minutes** to complete (5 min per app + overhead)
- Resource monitoring uses Docker's native stats API
- All metrics are collected in real-time during test execution
- Reports are cumulative - old reports are not deleted automatically

## Advanced Usage

### Custom Test Duration
Edit `scripts/generate-performance-report.sh` and modify the `test_duration` variable (default: 300 seconds).

### Custom Resource Collection Interval
Modify the `sleep` value in the `collect_stats` function (default: 1 second).

## Support

For issues or questions about report generation, check:
- Script logs in terminal output
- Docker container logs: `docker compose logs`
- Report file for any parsing issues

