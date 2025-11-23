#!/bin/bash

# Script to create a comparison document from existing Go and TypeScript reports

set -e

REPORT_DIR="reports"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
COMPARISON_FILE="${REPORT_DIR}/comparison_${TIMESTAMP}.md"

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

echo "Creating comparison from:" >&2
echo "  Go: $GO_REPORT" >&2
echo "  TypeScript: $TS_REPORT" >&2
echo "Output: $COMPARISON_FILE" >&2

# Extract Go metrics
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

# Extract TypeScript metrics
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

# Generate comparison document
cat > "$COMPARISON_FILE" << EOF
# Performance Comparison Report

**Generated:** $(date '+%Y-%m-%d %H:%M:%S')  
**Source Reports:**
- Go: $(basename "$GO_REPORT")
- TypeScript: $(basename "$TS_REPORT")

---

## Test Scenario

### Load Test Configuration

Both applications were tested using **K6** (a modern load testing tool) with identical test scenarios to ensure a fair comparison.

#### Load Pattern (5 Stages - Total Duration: ~5 minutes)

1. **Stage 1: Initial Ramp-Up (0-30 seconds)**
   - Gradually increase from 0 to 10 concurrent Virtual Users (VUs)
   - Purpose: Test initial load handling and application warm-up

2. **Stage 2: Continued Ramp-Up (30s - 1m 30s)**
   - Increase from 10 to 50 concurrent Virtual Users over 1 minute
   - Purpose: Test scalability as load increases

3. **Stage 3: Peak Load (1m 30s - 3m 30s)**
   - Maintain 100 concurrent Virtual Users for 2 minutes
   - Purpose: Test maximum capacity and stability under sustained high load

4. **Stage 4: Ramp-Down (3m 30s - 4m 30s)**
   - Gradually decrease from 100 to 50 concurrent Virtual Users
   - Purpose: Test recovery behavior as load decreases

5. **Stage 5: Final Ramp-Down (4m 30s - 5m)**
   - Gradually decrease from 50 to 0 Virtual Users
   - Purpose: Test graceful shutdown and resource cleanup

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

#### Test Conditions

- **Database State:** Database was cleared before each test to ensure consistent starting state
- **Test Environment:** Both applications tested sequentially to avoid resource contention
- **Test Endpoint:** POST /run (heavy data import operation)

---

## Performance Comparison

| Metric | Go Application | TypeScript Application | Winner |
|--------|----------------|----------------------|--------|
| **Total Requests** | $GO_TOTAL | $TS_TOTAL | $(if [ "$GO_TOTAL" -gt "$TS_TOTAL" ] 2>/dev/null; then echo "Go (+$((GO_TOTAL - TS_TOTAL)))"; elif [ "$TS_TOTAL" -gt "$GO_TOTAL" ] 2>/dev/null; then echo "TypeScript (+$((TS_TOTAL - GO_TOTAL)))"; else echo "Tie"; fi) |
| **Failed Requests** | $GO_FAILED | $TS_FAILED | $(if [ "$(echo "$GO_FAILED" | sed 's/%//' | awk '{print $1}')" -lt "$(echo "$TS_FAILED" | sed 's/%//' | awk '{print $1}')" ] 2>/dev/null; then echo "Go"; elif [ "$(echo "$TS_FAILED" | sed 's/%//' | awk '{print $1}')" -lt "$(echo "$GO_FAILED" | sed 's/%//' | awk '{print $1}')" ] 2>/dev/null; then echo "TypeScript"; else echo "Tie"; fi) |
| **Success Rate** | ${GO_SUCCESS_RATE}% | ${TS_SUCCESS_RATE}% | $(if [ "$(echo "$GO_SUCCESS_RATE" | cut -d'.' -f1)" -gt "$(echo "$TS_SUCCESS_RATE" | cut -d'.' -f1)" ] 2>/dev/null; then echo "Go"; elif [ "$(echo "$TS_SUCCESS_RATE" | cut -d'.' -f1)" -gt "$(echo "$GO_SUCCESS_RATE" | cut -d'.' -f1)" ] 2>/dev/null; then echo "TypeScript"; else echo "Tie"; fi) |
| **Average Response Time** | $GO_AVG_RESP | $TS_AVG_RESP | $(if [ "$GO_AVG_RESP" != "N/A" ] && [ "$TS_AVG_RESP" != "N/A" ]; then GO_MS=$(echo "$GO_AVG_RESP" | sed 's/ms//' | awk '{print $1}'); TS_MS=$(echo "$TS_AVG_RESP" | sed 's/ms//' | awk '{print $1}'); if [ "$(echo "$GO_MS < $TS_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then DIFF=$(awk "BEGIN {printf \"%.0f\", $TS_MS - $GO_MS}"); echo "Go (${DIFF}ms faster)"; elif [ "$(echo "$TS_MS < $GO_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then DIFF=$(awk "BEGIN {printf \"%.0f\", $GO_MS - $TS_MS}"); echo "TypeScript (${DIFF}ms faster)"; else echo "Tie"; fi; else echo "N/A"; fi) |
| **P95 Response Time** | $GO_P95 | $TS_P95 | $(if [ "$GO_P95" != "N/A" ] && [ "$TS_P95" != "N/A" ]; then GO_MS=$(echo "$GO_P95" | sed 's/ms//' | awk '{print $1}'); TS_MS=$(echo "$TS_P95" | sed 's/ms//' | awk '{print $1}'); if [ "$(echo "$GO_MS < $TS_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_MS < $GO_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript"; else echo "Tie"; fi; else echo "N/A"; fi) |
| **P99 Response Time** | $GO_P99 | $TS_P99 | $(if [ "$GO_P99" != "N/A" ] && [ "$TS_P99" != "N/A" ]; then GO_MS=$(echo "$GO_P99" | sed 's/ms//' | awk '{print $1}'); TS_MS=$(echo "$TS_P99" | sed 's/ms//' | awk '{print $1}'); if [ "$(echo "$GO_MS < $TS_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_MS < $GO_MS" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript"; else echo "Tie"; fi; else echo "N/A"; fi) |
| **Throughput** | ${GO_THROUGHPUT} req/s | ${TS_THROUGHPUT} req/s | $(if [ "$GO_THROUGHPUT" != "N/A" ] && [ "$TS_THROUGHPUT" != "N/A" ]; then if [ "$(echo "$GO_THROUGHPUT > $TS_THROUGHPUT" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_THROUGHPUT > $GO_THROUGHPUT" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript"; else echo "Tie"; fi; else echo "N/A"; fi) |
| **Test Duration** | ${GO_DURATION}s | ${TS_DURATION}s | - |

---

## Resource Usage Comparison

### Average Resource Usage

| Resource | Go Application | TypeScript Application | Difference | Winner |
|----------|----------------|----------------------|------------|--------|
| **CPU Usage** | ${GO_AVG_CPU}% | ${TS_AVG_CPU}% | $(awk "BEGIN {printf \"%.2f\", $GO_AVG_CPU - $TS_AVG_CPU}" 2>/dev/null || echo "N/A")% | $(if [ "$(echo "$GO_AVG_CPU < $TS_AVG_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go (more efficient)"; elif [ "$(echo "$TS_AVG_CPU < $GO_AVG_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript (more efficient)"; else echo "Tie"; fi) |
| **Memory Usage** | ${GO_AVG_MEM}% | ${TS_AVG_MEM}% | $(awk "BEGIN {printf \"%.2f\", $GO_AVG_MEM - $TS_AVG_MEM}" 2>/dev/null || echo "N/A")% | $(if [ "$(echo "$GO_AVG_MEM < $TS_AVG_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go (more efficient)"; elif [ "$(echo "$TS_AVG_MEM < $GO_AVG_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript (more efficient)"; else echo "Tie"; fi) |

### Peak Resource Usage

| Resource | Go Application | TypeScript Application | Difference | Winner |
|----------|----------------|----------------------|------------|--------|
| **CPU Usage** | ${GO_PEAK_CPU}% | ${TS_PEAK_CPU}% | $(awk "BEGIN {printf \"%.2f\", $GO_PEAK_CPU - $TS_PEAK_CPU}" 2>/dev/null || echo "N/A")% | $(if [ "$(echo "$GO_PEAK_CPU < $TS_PEAK_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go (lower peak)"; elif [ "$(echo "$TS_PEAK_CPU < $GO_PEAK_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript (lower peak)"; else echo "Tie"; fi) |
| **Memory Usage** | ${GO_PEAK_MEM}% | ${TS_PEAK_MEM}% | $(awk "BEGIN {printf \"%.2f\", $GO_PEAK_MEM - $TS_PEAK_MEM}" 2>/dev/null || echo "N/A")% | $(if [ "$(echo "$GO_PEAK_MEM < $TS_PEAK_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go (lower peak)"; elif [ "$(echo "$TS_PEAK_MEM < $GO_PEAK_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TypeScript (lower peak)"; else echo "Tie"; fi) |

### Resource Usage by Test Phase

| Test Phase | Go CPU | Go Memory | TS CPU | TS Memory | CPU Winner | Memory Winner |
|------------|--------|-----------|--------|-----------|------------|---------------|
| **Initial Ramp-Up (0-20%)** | ${GO_RAMP1_CPU}% | ${GO_RAMP1_MEM}% | ${TS_RAMP1_CPU}% | ${TS_RAMP1_MEM}% | $(if [ "$(echo "$GO_RAMP1_CPU < $TS_RAMP1_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP1_CPU < $GO_RAMP1_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) | $(if [ "$(echo "$GO_RAMP1_MEM < $TS_RAMP1_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP1_MEM < $GO_RAMP1_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) |
| **Continued Ramp-Up (20-40%)** | ${GO_RAMP2_CPU}% | ${GO_RAMP2_MEM}% | ${TS_RAMP2_CPU}% | ${TS_RAMP2_MEM}% | $(if [ "$(echo "$GO_RAMP2_CPU < $TS_RAMP2_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP2_CPU < $GO_RAMP2_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) | $(if [ "$(echo "$GO_RAMP2_MEM < $TS_RAMP2_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP2_MEM < $GO_RAMP2_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) |
| **Peak Load (40-60%)** | ${GO_PEAK_STATE_CPU}% | ${GO_PEAK_STATE_MEM}% | ${TS_PEAK_STATE_CPU}% | ${TS_PEAK_STATE_MEM}% | $(if [ "$(echo "$GO_PEAK_STATE_CPU < $TS_PEAK_STATE_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_PEAK_STATE_CPU < $GO_PEAK_STATE_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) | $(if [ "$(echo "$GO_PEAK_STATE_MEM < $TS_PEAK_STATE_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_PEAK_STATE_MEM < $GO_PEAK_STATE_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) |
| **Ramp-Down (60-80%)** | ${GO_RAMP3_CPU}% | ${GO_RAMP3_MEM}% | ${TS_RAMP3_CPU}% | ${TS_RAMP3_MEM}% | $(if [ "$(echo "$GO_RAMP3_CPU < $TS_RAMP3_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP3_CPU < $GO_RAMP3_CPU" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) | $(if [ "$(echo "$GO_RAMP3_MEM < $TS_RAMP3_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "Go"; elif [ "$(echo "$TS_RAMP3_MEM < $GO_RAMP3_MEM" | bc 2>/dev/null || echo "0")" = "1" ]; then echo "TS"; else echo "Tie"; fi) |

---

**Generated:** $(date '+%Y-%m-%d %H:%M:%S')  
**File:** $COMPARISON_FILE

EOF

echo "" >&2
echo "✓ Comparison file created: $COMPARISON_FILE" >&2

