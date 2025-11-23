# Performance Test Report - TypeScript Application

**Generated:** 2025-11-23 12:55:57  
**Application:** TypeScript
**Test Duration:** 305s (~5 minutes)

---

## Executive Summary

This report contains detailed performance and resource usage metrics for the **TypeScript** application under load testing conditions.

### Test Configuration

- **Load Test Tool:** K6
- **Test Duration:** 305 seconds
- **Test Endpoint:** POST /run (data import endpoint)
- **Load Pattern:** Ramp up to 100 VUs over 5 stages
- **Resource Monitoring:** Docker Stats (collected every 1 second)

---

## Performance Metrics (K6 Results)

| Metric | Value |
|--------|-------|
| **Total Requests** | 3982 |
| **Failed Requests** | 0.00% |
| **Average Response Time** | 3110.20ms |
| **P95 Response Time** | 3118.41ms |
| **P99 Response Time** | N/A |
| **Test Duration** | 305s |

### Performance Analysis

- **Request Throughput:** 13.06 requests/second
- **Success Rate:** 100.00%
- **Error Rate:** 0.00%

---

## Resource Usage Metrics

### Overall Resource Usage

| Resource | Average | Peak |
|----------|---------|------|
| **CPU Usage** | 0.16% | 3.20% |
| **Memory Usage** | 0.78% | 0.79% |
| **Memory Limit** | N/A MB |

### Resource Usage by Test State

Resource usage was monitored throughout different phases of the load test:

| State | CPU Usage | Memory Usage | Description |
|-------|-----------|--------------|-------------|
| **Ramp Up (0-20%)** | 0.32% | 0.79% | Initial load increase phase |
| **Ramp Up (20-40%)** | 0.20% | 0.78% | Continued load increase |
| **Peak Load (40-60%)** | 0.08% | 0.78% | Maximum load phase |
| **Ramp Down (60-80%)** | 0.11% | 0.78% | Load decrease phase |

### Resource Usage Analysis

- **CPU Efficiency:** Average CPU usage of 0.16% indicates good resource utilization
- **Memory Efficiency:** Average memory usage of 0.78% shows efficient memory consumption
- **Peak Resource Usage:** Peak CPU 3.20% and peak memory 0.79% occurred during maximum load

---

## Detailed Resource Timeline

Resource monitoring was collected every second during the test. Key observations:

### CPU Usage Timeline
- **Average CPU Usage:** 0.16%
- **Peak CPU Usage:** 3.20%
- **CPU Usage at Peak Load:** 0.08%

### Memory Usage Timeline
- **Average Memory Usage:** 0.78%
- **Peak Memory Usage:** 0.79%
- **Memory Usage at Peak Load:** 0.78%

### Resource Usage Patterns

1. **Initial Phase (0-20%):** CPU 0.32%, Memory 0.79%
2. **Growth Phase (20-40%):** CPU 0.20%, Memory 0.78%
3. **Peak Phase (40-60%):** CPU 0.08%, Memory 0.78%
4. **Decline Phase (60-80%):** CPU 0.11%, Memory 0.78%

---

## Test Environment

- **OS:** Darwin
- **Docker Version:** Docker version 27.4.0, build bde2b89
- **Test Tool:** K6
- **Database:** PostgreSQL 15
- **Monitoring:** Docker Stats API
- **Container:** test_performance_ts_app

---

## Recommendations

Based on the test results:

1. **Performance:** 
   Consider optimizing response times for better performance.

2. **Resource Efficiency:** 
   CPU usage is efficient. Application has headroom for additional load.

3. **Memory Usage:** 
   Memory usage is within acceptable limits.

---

## Notes

- All metrics were collected during the test execution
- Resource monitoring uses Docker's native stats API
- Response times are measured at the application level
- Memory limits may vary based on Docker configuration
- Test was run under isolated conditions

---

**Report Generated:** 2025-11-23 12:55:57  
**Report File:** reports/performance_report_typescript_20251123_124541.md

