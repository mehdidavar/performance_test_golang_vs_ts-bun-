# Performance Test Report - Go Application

**Generated:** 2025-11-23 11:58:50  
**Application:** Go
**Test Duration:** 302s (~5 minutes)

---

## Executive Summary

This report contains detailed performance and resource usage metrics for the **Go** application under load testing conditions.

### Test Configuration

- **Load Test Tool:** K6
- **Test Duration:** 302 seconds
- **Test Endpoint:** POST /run (data import endpoint)
- **Load Pattern:** Ramp up to 100 VUs over 5 stages
- **Resource Monitoring:** Docker Stats (collected every 1 second)

---

## Performance Metrics (K6 Results)

| Metric | Value |
|--------|-------|
| **Total Requests** | 7765 |
| **Failed Requests** | 0.00% |
| **Average Response Time** | 1090.96ms |
| **P95 Response Time** | 2179.39ms |
| **P99 Response Time** | N/A |
| **Test Duration** | 302s |

### Performance Analysis

- **Request Throughput:** 25.71 requests/second
- **Success Rate:** 100.00%
- **Error Rate:** 0.00%

---

## Resource Usage Metrics

### Overall Resource Usage

| Resource | Average | Peak |
|----------|---------|------|
| **CPU Usage** | 0.56% | 2.60% |
| **Memory Usage** | 1.93% | 1.95% |
| **Memory Limit** | N/A MB |

### Resource Usage by Test State

Resource usage was monitored throughout different phases of the load test:

| State | CPU Usage | Memory Usage | Description |
|-------|-----------|--------------|-------------|
| **Ramp Up (0-20%)** | 0.03% | 1.91% | Initial load increase phase |
| **Ramp Up (20-40%)** | 0.06% | 1.94% | Continued load increase |
| **Peak Load (40-60%)** | 0.18% | 1.94% | Maximum load phase |
| **Ramp Down (60-80%)** | 0.07% | 1.94% | Load decrease phase |

### Resource Usage Analysis

- **CPU Efficiency:** Average CPU usage of 0.56% indicates good resource utilization
- **Memory Efficiency:** Average memory usage of 1.93% shows efficient memory consumption
- **Peak Resource Usage:** Peak CPU 2.60% and peak memory 1.95% occurred during maximum load

---

## Detailed Resource Timeline

Resource monitoring was collected every second during the test. Key observations:

### CPU Usage Timeline
- **Average CPU Usage:** 0.56%
- **Peak CPU Usage:** 2.60%
- **CPU Usage at Peak Load:** 0.18%

### Memory Usage Timeline
- **Average Memory Usage:** 1.93%
- **Peak Memory Usage:** 1.95%
- **Memory Usage at Peak Load:** 1.94%

### Resource Usage Patterns

1. **Initial Phase (0-20%):** CPU 0.03%, Memory 1.91%
2. **Growth Phase (20-40%):** CPU 0.06%, Memory 1.94%
3. **Peak Phase (40-60%):** CPU 0.18%, Memory 1.94%
4. **Decline Phase (60-80%):** CPU 0.07%, Memory 1.94%

---

## Test Environment

- **OS:** Darwin
- **Docker Version:** Docker version 27.4.0, build bde2b89
- **Test Tool:** K6
- **Database:** PostgreSQL 15
- **Monitoring:** Docker Stats API
- **Container:** test_performance_app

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

**Report Generated:** 2025-11-23 11:58:50  
**Report File:** reports/performance_report_go_20251123_114835.md

