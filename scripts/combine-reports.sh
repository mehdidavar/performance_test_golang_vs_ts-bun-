#!/bin/bash

# Script to combine existing separate reports into one comprehensive report
# Reads existing Go and TypeScript report files and creates a combined report

set -e

REPORT_DIR="reports"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
COMBINED_REPORT="${REPORT_DIR}/performance_report_combined_${TIMESTAMP}.md"

# Find the most recent Go and TypeScript reports
GO_REPORT=$(ls -t ${REPORT_DIR}/performance_report_go_*.md 2>/dev/null | head -1)
TS_REPORT=$(ls -t ${REPORT_DIR}/performance_report_typescript_*.md 2>/dev/null | head -1)

if [ -z "$GO_REPORT" ] || [ ! -f "$GO_REPORT" ]; then
    echo "Error: Go report not found in $REPORT_DIR" >&2
    exit 1
fi

if [ -z "$TS_REPORT" ] || [ ! -f "$TS_REPORT" ]; then
    echo "Error: TypeScript report not found in $REPORT_DIR" >&2
    exit 1
fi

echo "Reading Go report: $GO_REPORT" >&2
echo "Reading TypeScript report: $TS_REPORT" >&2
echo "Generating combined report: $COMBINED_REPORT" >&2

# Function to extract value from markdown table
extract_value() {
    local file=$1
    local label=$2
    grep -A 1 "^\*\*${label}\*\*" "$file" | tail -1 | awk -F'|' '{print $3}' | xargs
}

# Function to extract value from Performance Analysis section
extract_analysis_value() {
    local file=$1
    local label=$2
    grep -E "^\*\*${label}:\*\*" "$file" | sed "s/.*${label}:\*\* //" | sed 's/ .*$//'
}

# Extract Go metrics (from Performance Metrics section)
GO_TOTAL=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$GO_REPORT" | grep "| \*\*Total Requests\*\* |" | awk -F'|' '{print $3}' | xargs)
GO_FAILED=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$GO_REPORT" | grep "| \*\*Failed Requests\*\* |" | awk -F'|' '{print $3}' | xargs)
GO_AVG_RESP=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$GO_REPORT" | grep "| \*\*Average Response Time\*\* |" | awk -F'|' '{print $3}' | xargs)
GO_P95=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$GO_REPORT" | grep "| \*\*P95 Response Time\*\* |" | awk -F'|' '{print $3}' | xargs)
GO_P99=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$GO_REPORT" | grep "| \*\*P99 Response Time\*\* |" | awk -F'|' '{print $3}' | xargs)
GO_DURATION=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$GO_REPORT" | grep "| \*\*Test Duration\*\* |" | awk -F'|' '{print $3}' | sed 's/s//' | xargs)
GO_THROUGHPUT=$(grep "Request Throughput" "$GO_REPORT" | sed 's/.*Request Throughput:\*\* //' | sed 's/ requests.*$//' | xargs)
GO_SUCCESS_RATE=$(grep "Success Rate" "$GO_REPORT" | sed 's/.*Success Rate:\*\* //' | sed 's/%.*$//' | xargs)
GO_AVG_CPU=$(sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$GO_REPORT" | grep "| \*\*CPU Usage\*\* |" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
GO_PEAK_CPU=$(sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$GO_REPORT" | grep "| \*\*CPU Usage\*\* |" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
GO_AVG_MEM=$(sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$GO_REPORT" | grep "| \*\*Memory Usage\*\* |" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
GO_PEAK_MEM=$(sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$GO_REPORT" | grep "| \*\*Memory Usage\*\* |" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
GO_RAMP1_CPU=$(grep "Ramp Up (0-20%)" "$GO_REPORT" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
GO_RAMP1_MEM=$(grep "Ramp Up (0-20%)" "$GO_REPORT" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
GO_RAMP2_CPU=$(grep "Ramp Up (20-40%)" "$GO_REPORT" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
GO_RAMP2_MEM=$(grep "Ramp Up (20-40%)" "$GO_REPORT" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
GO_PEAK_STATE_CPU=$(grep "Peak Load (40-60%)" "$GO_REPORT" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
GO_PEAK_STATE_MEM=$(grep "Peak Load (40-60%)" "$GO_REPORT" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
GO_RAMP3_CPU=$(grep "Ramp Down (60-80%)" "$GO_REPORT" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
GO_RAMP3_MEM=$(grep "Ramp Down (60-80%)" "$GO_REPORT" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
GO_GENERATED=$(grep "^\*\*Generated:\*\*" "$GO_REPORT" | sed 's/.*\*\*Generated:\*\* //' | sed 's/  .*$//')

# Extract TypeScript metrics (from Performance Metrics section)
TS_TOTAL=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$TS_REPORT" | grep "| \*\*Total Requests\*\* |" | awk -F'|' '{print $3}' | xargs)
TS_FAILED=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$TS_REPORT" | grep "| \*\*Failed Requests\*\* |" | awk -F'|' '{print $3}' | xargs)
TS_AVG_RESP=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$TS_REPORT" | grep "| \*\*Average Response Time\*\* |" | awk -F'|' '{print $3}' | xargs)
TS_P95=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$TS_REPORT" | grep "| \*\*P95 Response Time\*\* |" | awk -F'|' '{print $3}' | xargs)
TS_P99=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$TS_REPORT" | grep "| \*\*P99 Response Time\*\* |" | awk -F'|' '{print $3}' | xargs)
TS_DURATION=$(sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$TS_REPORT" | grep "| \*\*Test Duration\*\* |" | awk -F'|' '{print $3}' | sed 's/s//' | xargs)
TS_THROUGHPUT=$(grep "Request Throughput" "$TS_REPORT" | sed 's/.*Request Throughput:\*\* //' | sed 's/ requests.*$//' | xargs)
TS_SUCCESS_RATE=$(grep "Success Rate" "$TS_REPORT" | sed 's/.*Success Rate:\*\* //' | sed 's/%.*$//' | xargs)
TS_AVG_CPU=$(sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$TS_REPORT" | grep "| \*\*CPU Usage\*\* |" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
TS_PEAK_CPU=$(sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$TS_REPORT" | grep "| \*\*CPU Usage\*\* |" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
TS_AVG_MEM=$(sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$TS_REPORT" | grep "| \*\*Memory Usage\*\* |" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
TS_PEAK_MEM=$(sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$TS_REPORT" | grep "| \*\*Memory Usage\*\* |" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
TS_RAMP1_CPU=$(grep "Ramp Up (0-20%)" "$TS_REPORT" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
TS_RAMP1_MEM=$(grep "Ramp Up (0-20%)" "$TS_REPORT" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
TS_RAMP2_CPU=$(grep "Ramp Up (20-40%)" "$TS_REPORT" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
TS_RAMP2_MEM=$(grep "Ramp Up (20-40%)" "$TS_REPORT" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
TS_PEAK_STATE_CPU=$(grep "Peak Load (40-60%)" "$TS_REPORT" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
TS_PEAK_STATE_MEM=$(grep "Peak Load (40-60%)" "$TS_REPORT" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
TS_RAMP3_CPU=$(grep "Ramp Down (60-80%)" "$TS_REPORT" | awk -F'|' '{print $3}' | sed 's/%//' | xargs)
TS_RAMP3_MEM=$(grep "Ramp Down (60-80%)" "$TS_REPORT" | awk -F'|' '{print $4}' | sed 's/%//' | xargs)
TS_GENERATED=$(grep "^\*\*Generated:\*\*" "$TS_REPORT" | sed 's/.*\*\*Generated:\*\* //' | sed 's/  .*$//')

# Generate combined report
cat > "$COMBINED_REPORT" << EOF
# Performance Test Report - Combined Analysis

**Generated:** $(date '+%Y-%m-%d %H:%M:%S')  
**Source Reports:** 
- Go: ${GO_REPORT} (Generated: ${GO_GENERATED})
- TypeScript: ${TS_REPORT} (Generated: ${TS_GENERATED})
**Test Duration:** Go: ${GO_DURATION}s (~$(awk "BEGIN {printf \"%.0f\", $GO_DURATION / 60}" 2>/dev/null || echo "0") min) | TypeScript: ${TS_DURATION}s (~$(awk "BEGIN {printf \"%.0f\", $TS_DURATION / 60}" 2>/dev/null || echo "0") min)

---

## Executive Summary

This comprehensive report compares the performance of **Go** and **TypeScript** applications under identical load testing conditions. Both applications were tested using the same test scenarios, database state, and resource monitoring to ensure a fair comparison.

### Test Overview

This performance test evaluates how both applications handle:
- **Heavy data import operations** (POST /run endpoint)
- **Gradually increasing load** (ramp-up pattern)
- **Sustained peak load** (100 concurrent users)
- **Gradual load decrease** (ramp-down pattern)

---

## Test Scenarios Explained

### K6 Load Test Scenario

The performance test uses **K6** (a modern load testing tool) to simulate real-world user behavior. Here's what happens during the test:

#### Load Pattern (5 Stages - Total Duration: ~5 minutes)

1. **Stage 1: Initial Ramp-Up (0-30 seconds)**
   - **Target:** 10 Virtual Users (VUs)
   - **What it means:** Gradually increase from 0 to 10 concurrent users over 30 seconds
   - **Purpose:** Test how the application handles initial load and warm-up

2. **Stage 2: Continued Ramp-Up (30s - 1m 30s)**
   - **Target:** 50 Virtual Users
   - **What it means:** Increase from 10 to 50 concurrent users over 1 minute
   - **Purpose:** Test scalability as load increases

3. **Stage 3: Peak Load (1m 30s - 3m 30s)**
   - **Target:** 100 Virtual Users (maintained for 2 minutes)
   - **What it means:** Keep 100 concurrent users making requests continuously
   - **Purpose:** Test maximum capacity and stability under sustained high load

4. **Stage 4: Ramp-Down (3m 30s - 4m 30s)**
   - **Target:** 50 Virtual Users
   - **What it means:** Gradually decrease from 100 to 50 concurrent users
   - **Purpose:** Test recovery behavior as load decreases

5. **Stage 5: Final Ramp-Down (4m 30s - 5m)**
   - **Target:** 0 Virtual Users
   - **What it means:** Gradually decrease from 50 to 0 users
   - **Purpose:** Test graceful shutdown and resource cleanup

#### What Each Virtual User Does

Each Virtual User (VU) simulates a real user making requests:
- **Request Type:** POST /run (data import endpoint)
- **Frequency:** One request per second per user
- **Validation:** Each response is checked for:
  - HTTP status code 200 (success)
  - Response contains \`success\` field
  - Response contains \`duration\` field

#### Performance Thresholds

The test defines acceptable performance limits:
- **95th percentile response time:** Must be under 30 seconds
- **99th percentile response time:** Must be under 60 seconds
- **Error rate:** Must be less than 1%

#### Resource Monitoring

During the entire test, system resources are monitored:
- **CPU Usage:** Collected every second to track processing load
- **Memory Usage:** Collected every second to track memory consumption
- **Collection Method:** Docker Stats API (native container metrics)

---

## Go Application Results

### Performance Metrics

| Metric | Value |
|--------|-------|
| **Total Requests** | $GO_TOTAL |
| **Failed Requests** | $GO_FAILED |
| **Success Rate** | ${GO_SUCCESS_RATE}% |
| **Average Response Time** | $GO_AVG_RESP |
| **P95 Response Time** | $GO_P95 |
| **P99 Response Time** | $GO_P99 |
| **Test Duration** | ${GO_DURATION}s |
| **Throughput** | ${GO_THROUGHPUT} requests/second |

### Resource Usage

#### Overall Resource Usage

| Resource | Average | Peak |
|----------|---------|------|
| **CPU Usage** | ${GO_AVG_CPU}% | ${GO_PEAK_CPU}% |
| **Memory Usage** | ${GO_AVG_MEM}% | ${GO_PEAK_MEM}% |

#### Resource Usage by Test Phase

| Phase | CPU Usage | Memory Usage | Description |
|-------|-----------|--------------|-------------|
| **Initial Ramp-Up (0-20%)** | ${GO_RAMP1_CPU}% | ${GO_RAMP1_MEM}% | Starting from 0 to 10 users |
| **Continued Ramp-Up (20-40%)** | ${GO_RAMP2_CPU}% | ${GO_RAMP2_MEM}% | Scaling from 10 to 50 users |
| **Peak Load (40-60%)** | ${GO_PEAK_STATE_CPU}% | ${GO_PEAK_STATE_MEM}% | Sustained 100 concurrent users |
| **Ramp-Down (60-80%)** | ${GO_RAMP3_CPU}% | ${GO_RAMP3_MEM}% | Decreasing from 100 to 50 users |

---

## TypeScript Application Results

### Performance Metrics

| Metric | Value |
|--------|-------|
| **Total Requests** | $TS_TOTAL |
| **Failed Requests** | $TS_FAILED |
| **Success Rate** | ${TS_SUCCESS_RATE}% |
| **Average Response Time** | $TS_AVG_RESP |
| **P95 Response Time** | $TS_P95 |
| **P99 Response Time** | $TS_P99 |
| **Test Duration** | ${TS_DURATION}s |
| **Throughput** | ${TS_THROUGHPUT} requests/second |

### Resource Usage

#### Overall Resource Usage

| Resource | Average | Peak |
|----------|---------|------|
| **CPU Usage** | ${TS_AVG_CPU}% | ${TS_PEAK_CPU}% |
| **Memory Usage** | ${TS_AVG_MEM}% | ${TS_PEAK_MEM}% |

#### Resource Usage by Test Phase

| Phase | CPU Usage | Memory Usage | Description |
|-------|-----------|--------------|-------------|
| **Initial Ramp-Up (0-20%)** | ${TS_RAMP1_CPU}% | ${TS_RAMP1_MEM}% | Starting from 0 to 10 users |
| **Continued Ramp-Up (20-40%)** | ${TS_RAMP2_CPU}% | ${TS_RAMP2_MEM}% | Scaling from 10 to 50 users |
| **Peak Load (40-60%)** | ${TS_PEAK_STATE_CPU}% | ${TS_PEAK_STATE_MEM}% | Sustained 100 concurrent users |
| **Ramp-Down (60-80%)** | ${TS_RAMP3_CPU}% | ${TS_RAMP3_MEM}% | Decreasing from 100 to 50 users |

---

## Comprehensive Comparison

### Performance Comparison

| Metric | Go Application | TypeScript Application | Winner |
|--------|----------------|----------------------|--------|
| **Total Requests** | $GO_TOTAL | $TS_TOTAL | $(if [ "$GO_TOTAL" -gt "$TS_TOTAL" ] 2>/dev/null; then echo "Go (+$((GO_TOTAL - TS_TOTAL)))"; elif [ "$TS_TOTAL" -gt "$GO_TOTAL" ] 2>/dev/null; then echo "TypeScript (+$((TS_TOTAL - GO_TOTAL)))"; else echo "Tie"; fi) |
| **Failed Requests** | $GO_FAILED | $TS_FAILED | $(if [ "$(echo "$GO_FAILED" | sed 's/%//' | awk '{print $1}')" -lt "$(echo "$TS_FAILED" | sed 's/%//' | awk '{print $1}')" ] 2>/dev/null; then echo "Go"; elif [ "$(echo "$TS_FAILED" | sed 's/%//' | awk '{print $1}')" -lt "$(echo "$GO_FAILED" | sed 's/%//' | awk '{print $1}')" ] 2>/dev/null; then echo "TypeScript"; else echo "Tie"; fi) |
| **Success Rate** | ${GO_SUCCESS_RATE}% | ${TS_SUCCESS_RATE}% | $(if [ "$(echo "$GO_SUCCESS_RATE" | cut -d'.' -f1)" -gt "$(echo "$TS_SUCCESS_RATE" | cut -d'.' -f1)" ] 2>/dev/null; then echo "Go"; elif [ "$(echo "$TS_SUCCESS_RATE" | cut -d'.' -f1)" -gt "$(echo "$GO_SUCCESS_RATE" | cut -d'.' -f1)" ] 2>/dev/null; then echo "TypeScript"; else echo "Tie"; fi) |
| **Average Response Time** | $GO_AVG_RESP | $TS_AVG_RESP | $(if [ "$GO_AVG_RESP" != "N/A" ] && [ "$TS_AVG_RESP" != "N/A" ]; then GO_MS=$(echo "$GO_AVG_RESP" | sed 's/ms//' | awk '{print $1}'); TS_MS=$(echo "$TS_AVG_RESP" | sed 's/ms//' | awk '{print $1}'); if [ "$(echo "$GO_MS < $TS_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then DIFF=$(awk "BEGIN {printf \"%.0f\", $TS_MS - $GO_MS}"); echo "Go (${DIFF}ms faster)"; elif [ "$(echo "$TS_MS < $GO_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then DIFF=$(awk "BEGIN {printf \"%.0f\", $GO_MS - $TS_MS}"); echo "TypeScript (${DIFF}ms faster)"; else echo "Tie"; fi; else echo "N/A"; fi) |
| **P95 Response Time** | $GO_P95 | $TS_P95 | $(if [ "$GO_P95" != "N/A" ] && [ "$TS_P95" != "N/A" ]; then GO_MS=$(echo "$GO_P95" | sed 's/ms//' | awk '{print $1}'); TS_MS=$(echo "$TS_P95" | sed 's/ms//' | awk '{print $1}'); if [ "$(echo "$GO_MS < $TS_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_MS < $GO_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript"; else echo "Tie"; fi; else echo "N/A"; fi) |
| **P99 Response Time** | $GO_P99 | $TS_P99 | $(if [ "$GO_P99" != "N/A" ] && [ "$TS_P99" != "N/A" ]; then GO_MS=$(echo "$GO_P99" | sed 's/ms//' | awk '{print $1}'); TS_MS=$(echo "$TS_P99" | sed 's/ms//' | awk '{print $1}'); if [ "$(echo "$GO_MS < $TS_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_MS < $GO_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript"; else echo "Tie"; fi; else echo "N/A"; fi) |
| **Throughput** | ${GO_THROUGHPUT} req/s | ${TS_THROUGHPUT} req/s | $(if [ "$GO_THROUGHPUT" != "N/A" ] && [ "$TS_THROUGHPUT" != "N/A" ]; then if [ "$(echo "$GO_THROUGHPUT > $TS_THROUGHPUT" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_THROUGHPUT > $GO_THROUGHPUT" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript"; else echo "Tie"; fi; else echo "N/A"; fi) |

### Resource Usage Comparison

#### Average Resource Usage

| Resource | Go Application | TypeScript Application | Difference | Winner |
|----------|----------------|----------------------|------------|--------|
| **CPU Usage (Avg)** | ${GO_AVG_CPU}% | ${TS_AVG_CPU}% | $(awk "BEGIN {printf \"%.2f\", $GO_AVG_CPU - $TS_AVG_CPU}" 2>/dev/null || echo "N/A")% | $(if [ "$(echo "$GO_AVG_CPU < $TS_AVG_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go (more efficient)"; elif [ "$(echo "$TS_AVG_CPU < $GO_AVG_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript (more efficient)"; else echo "Tie"; fi) |
| **Memory Usage (Avg)** | ${GO_AVG_MEM}% | ${TS_AVG_MEM}% | $(awk "BEGIN {printf \"%.2f\", $GO_AVG_MEM - $TS_AVG_MEM}" 2>/dev/null || echo "N/A")% | $(if [ "$(echo "$GO_AVG_MEM < $TS_AVG_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go (more efficient)"; elif [ "$(echo "$TS_AVG_MEM < $GO_AVG_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript (more efficient)"; else echo "Tie"; fi) |

#### Peak Resource Usage

| Resource | Go Application | TypeScript Application | Difference | Winner |
|----------|----------------|----------------------|------------|--------|
| **CPU Usage (Peak)** | ${GO_PEAK_CPU}% | ${TS_PEAK_CPU}% | $(awk "BEGIN {printf \"%.2f\", $GO_PEAK_CPU - $TS_PEAK_CPU}" 2>/dev/null || echo "N/A")% | $(if [ "$(echo "$GO_PEAK_CPU < $TS_PEAK_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go (lower peak)"; elif [ "$(echo "$TS_PEAK_CPU < $GO_PEAK_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript (lower peak)"; else echo "Tie"; fi) |
| **Memory Usage (Peak)** | ${GO_PEAK_MEM}% | ${TS_PEAK_MEM}% | $(awk "BEGIN {printf \"%.2f\", $GO_PEAK_MEM - $TS_PEAK_MEM}" 2>/dev/null || echo "N/A")% | $(if [ "$(echo "$GO_PEAK_MEM < $TS_PEAK_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go (lower peak)"; elif [ "$(echo "$TS_PEAK_MEM < $GO_PEAK_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript (lower peak)"; else echo "Tie"; fi) |

### Resource Usage by Test Phase Comparison

| Test Phase | Go CPU | Go Memory | TS CPU | TS Memory | CPU Winner | Memory Winner |
|------------|--------|-----------|--------|-----------|------------|---------------|
| **Initial Ramp-Up** | ${GO_RAMP1_CPU}% | ${GO_RAMP1_MEM}% | ${TS_RAMP1_CPU}% | ${TS_RAMP1_MEM}% | $(if [ "$(echo "$GO_RAMP1_CPU < $TS_RAMP1_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP1_CPU < $GO_RAMP1_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) | $(if [ "$(echo "$GO_RAMP1_MEM < $TS_RAMP1_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP1_MEM < $GO_RAMP1_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) |
| **Continued Ramp-Up** | ${GO_RAMP2_CPU}% | ${GO_RAMP2_MEM}% | ${TS_RAMP2_CPU}% | ${TS_RAMP2_MEM}% | $(if [ "$(echo "$GO_RAMP2_CPU < $TS_RAMP2_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP2_CPU < $GO_RAMP2_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) | $(if [ "$(echo "$GO_RAMP2_MEM < $TS_RAMP2_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP2_MEM < $GO_RAMP2_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) |
| **Peak Load** | ${GO_PEAK_STATE_CPU}% | ${GO_PEAK_STATE_MEM}% | ${TS_PEAK_STATE_CPU}% | ${TS_PEAK_STATE_MEM}% | $(if [ "$(echo "$GO_PEAK_STATE_CPU < $TS_PEAK_STATE_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_PEAK_STATE_CPU < $GO_PEAK_STATE_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) | $(if [ "$(echo "$GO_PEAK_STATE_MEM < $TS_PEAK_STATE_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_PEAK_STATE_MEM < $GO_PEAK_STATE_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) |
| **Ramp-Down** | ${GO_RAMP3_CPU}% | ${GO_RAMP3_MEM}% | ${TS_RAMP3_CPU}% | ${TS_RAMP3_MEM}% | $(if [ "$(echo "$GO_RAMP3_CPU < $TS_RAMP3_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP3_CPU < $GO_RAMP3_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) | $(if [ "$(echo "$GO_RAMP3_MEM < $TS_RAMP3_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP3_MEM < $GO_RAMP3_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) |

---

## Key Findings & Analysis

### Performance Analysis

$(if [ "$GO_TOTAL" -gt "$TS_TOTAL" ] 2>/dev/null; then
    echo "- **Request Volume:** Go application processed **$((GO_TOTAL - TS_TOTAL)) more requests** than TypeScript, indicating better throughput capability."
elif [ "$TS_TOTAL" -gt "$GO_TOTAL" ] 2>/dev/null; then
    echo "- **Request Volume:** TypeScript application processed **$((TS_TOTAL - GO_TOTAL)) more requests** than Go, indicating better throughput capability."
else
    echo "- **Request Volume:** Both applications processed similar numbers of requests, showing comparable throughput."
fi)

$(if [ "$GO_AVG_RESP" != "N/A" ] && [ "$TS_AVG_RESP" != "N/A" ]; then
    GO_MS=$(echo "$GO_AVG_RESP" | sed 's/ms//' | awk '{print $1}')
    TS_MS=$(echo "$TS_AVG_RESP" | sed 's/ms//' | awk '{print $1}')
    if [ "$(echo "$GO_MS < $TS_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then
        DIFF=$(awk "BEGIN {printf \"%.2f\", $TS_MS - $GO_MS}")
        echo "- **Response Time:** Go application responds **${DIFF}ms faster** on average, providing better user experience."
    elif [ "$(echo "$TS_MS < $GO_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then
        DIFF=$(awk "BEGIN {printf \"%.2f\", $GO_MS - $TS_MS}")
        echo "- **Response Time:** TypeScript application responds **${DIFF}ms faster** on average, providing better user experience."
    else
        echo "- **Response Time:** Both applications show similar average response times."
    fi
else
    echo "- **Response Time:** Response time data is incomplete for comparison."
fi)

$(if [ "$GO_FAILED" != "N/A" ] && [ "$TS_FAILED" != "N/A" ]; then
    GO_FAILED_NUM=$(echo "$GO_FAILED" | sed 's/%//' | awk '{print $1}')
    TS_FAILED_NUM=$(echo "$TS_FAILED" | sed 's/%//' | awk '{print $1}')
    if [ "$(echo "$GO_FAILED_NUM < $TS_FAILED_NUM" | bc 2>/dev/null || echo "0")" = "1" ]; then
        echo "- **Reliability:** Go application shows **better reliability** with lower error rate."
    elif [ "$(echo "$TS_FAILED_NUM < $GO_FAILED_NUM" | bc 2>/dev/null || echo "0")" = "1" ]; then
        echo "- **Reliability:** TypeScript application shows **better reliability** with lower error rate."
    else
        echo "- **Reliability:** Both applications show similar reliability with comparable error rates."
    fi
else
    echo "- **Reliability:** Error rate data is incomplete for comparison."
fi)

### Resource Efficiency Analysis

$(if [ "$GO_AVG_CPU" != "N/A" ] && [ "$TS_AVG_CPU" != "N/A" ]; then
    DIFF=$(awk "BEGIN {printf \"%.2f\", $GO_AVG_CPU - $TS_AVG_CPU}")
    if [ "$(echo "$GO_AVG_CPU < $TS_AVG_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then
        echo "- **CPU Efficiency:** Go application uses **${DIFF}% less CPU** on average, making it more resource-efficient."
    elif [ "$(echo "$TS_AVG_CPU < $GO_AVG_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then
        DIFF=$(awk "BEGIN {printf \"%.2f\", $TS_AVG_CPU - $GO_AVG_CPU}")
        echo "- **CPU Efficiency:** TypeScript application uses **${DIFF}% less CPU** on average, making it more resource-efficient."
    else
        echo "- **CPU Efficiency:** Both applications show similar CPU usage patterns."
    fi
else
    echo "- **CPU Efficiency:** CPU usage data is incomplete for comparison."
fi)

$(if [ "$GO_AVG_MEM" != "N/A" ] && [ "$TS_AVG_MEM" != "N/A" ]; then
    DIFF=$(awk "BEGIN {printf \"%.2f\", $GO_AVG_MEM - $TS_AVG_MEM}")
    if [ "$(echo "$GO_AVG_MEM < $TS_AVG_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then
        echo "- **Memory Efficiency:** Go application uses **${DIFF}% less memory** on average, indicating better memory management."
    elif [ "$(echo "$TS_AVG_MEM < $GO_AVG_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then
        DIFF=$(awk "BEGIN {printf \"%.2f\", $TS_AVG_MEM - $GO_AVG_MEM}")
        echo "- **Memory Efficiency:** TypeScript application uses **${DIFF}% less memory** on average, indicating better memory management."
    else
        echo "- **Memory Efficiency:** Both applications show similar memory usage patterns."
    fi
else
    echo "- **Memory Efficiency:** Memory usage data is incomplete for comparison."
fi)

---

## Recommendations

Based on the comprehensive comparison:

1. **Performance Winner:** $(if [ "$GO_TOTAL" -gt "$TS_TOTAL" ] 2>/dev/null && [ "$GO_AVG_RESP" != "N/A" ] && [ "$TS_AVG_RESP" != "N/A" ]; then GO_MS=$(echo "$GO_AVG_RESP" | sed 's/ms//' | awk '{print $1}'); TS_MS=$(echo "$TS_AVG_RESP" | sed 's/ms//' | awk '{print $1}'); if [ "$(echo "$GO_MS < $TS_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go application shows better overall performance with higher throughput and faster response times."; elif [ "$(echo "$TS_MS < $GO_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript application shows better overall performance with higher throughput and faster response times."; else echo "Both applications show comparable performance."; fi; else echo "Performance comparison requires more data."; fi)

2. **Resource Efficiency:** $(if [ "$GO_AVG_CPU" != "N/A" ] && [ "$TS_AVG_CPU" != "N/A" ]; then if [ "$(echo "$GO_AVG_CPU < $TS_AVG_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go application is more CPU-efficient and can handle more load with the same resources."; elif [ "$(echo "$TS_AVG_CPU < $GO_AVG_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript application is more CPU-efficient and can handle more load with the same resources."; else echo "Both applications show similar resource efficiency."; fi; else echo "Resource efficiency comparison requires more data."; fi)

3. **Scalability:** Both applications were tested under identical conditions. Consider the following:
   - Response times under peak load (100 concurrent users)
   - Resource usage patterns during different load phases
   - Error rates and reliability under stress

4. **Production Considerations:**
   - Monitor both applications under real-world traffic patterns
   - Consider cost implications of resource usage
   - Evaluate development and maintenance factors beyond performance

---

## Test Environment

- **OS:** $(uname -s)
- **Docker Version:** $(docker --version 2>/dev/null || echo "N/A")
- **Test Tool:** K6 (latest)
- **Database:** PostgreSQL 15
- **Monitoring:** Docker Stats API
- **Test Method:** Identical scenarios, database cleared before each test

---

## Notes

- This report combines data from existing separate reports:
  - Go report: \`${GO_REPORT}\`
  - TypeScript report: \`${TS_REPORT}\`
- All tests were run under **identical conditions** to ensure fair comparison
- **Database was cleared** before each test to ensure consistent starting state
- Resource monitoring was collected using Docker's native stats API
- Response times are measured at the application level
- Both applications were tested sequentially to avoid resource contention
- Test scenarios simulate real-world data import operations

---

**Report Generated:** $(date '+%Y-%m-%d %H:%M:%S')  
**Report File:** $COMBINED_REPORT

EOF

echo "" >&2
echo "==========================================" >&2
echo "✓ Combined Report Generated Successfully!" >&2
echo "==========================================" >&2
echo "Report saved to: $COMBINED_REPORT" >&2
echo "" >&2

