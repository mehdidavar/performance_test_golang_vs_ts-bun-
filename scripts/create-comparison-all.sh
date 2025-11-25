#!/bin/bash

# Script to create a comparison document from all three app reports

set -e

REPORT_DIR="reports"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
COMPARISON_FILE="${REPORT_DIR}/comparison_all_apps_${TIMESTAMP}.md"

# Find the most recent reports for all three apps
GO_REPORT=$(ls -t ${REPORT_DIR}/performance_report_go_*.md 2>/dev/null | head -1)
TS_REPORT=$(ls -t ${REPORT_DIR}/performance_report_typescript_*.md 2>/dev/null | head -1)
ELYSIA_REPORT=$(ls -t ${REPORT_DIR}/performance_report_typescript-elysia_*.md 2>/dev/null | head -1)

# Check if all reports exist
MISSING_REPORTS=()
if [ -z "$GO_REPORT" ] || [ ! -f "$GO_REPORT" ]; then
    MISSING_REPORTS+=("Go")
fi

if [ -z "$TS_REPORT" ] || [ ! -f "$TS_REPORT" ]; then
    MISSING_REPORTS+=("TypeScript/Express")
fi

if [ -z "$ELYSIA_REPORT" ] || [ ! -f "$ELYSIA_REPORT" ]; then
    MISSING_REPORTS+=("TypeScript/Elysia")
fi

if [ ${#MISSING_REPORTS[@]} -gt 0 ]; then
    echo "Error: Missing reports in $REPORT_DIR:" >&2
    for app in "${MISSING_REPORTS[@]}"; do
        echo "  - $app" >&2
    done
    echo "" >&2
    echo "Please generate reports first using:" >&2
    echo "  make generate-report APP=all" >&2
    exit 1
fi

echo "Creating comparison from:" >&2
echo "  Go: $GO_REPORT" >&2
echo "  TypeScript/Express: $TS_REPORT" >&2
echo "  TypeScript/Elysia: $ELYSIA_REPORT" >&2
echo "Output: $COMPARISON_FILE" >&2

# Function to extract metric from report
extract_metric() {
    local report=$1
    local metric=$2
    
    case "$metric" in
        total_requests)
            sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$report" | grep "| \*\*Total Requests\*\* |" | awk -F'|' '{print $3}' | xargs
            ;;
        failed_requests)
            sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$report" | grep "| \*\*Failed Requests\*\* |" | awk -F'|' '{print $3}' | xargs
            ;;
        avg_response)
            sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$report" | grep "| \*\*Average Response Time\*\* |" | awk -F'|' '{print $3}' | xargs
            ;;
        p95_response)
            sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$report" | grep "| \*\*P95 Response Time\*\* |" | awk -F'|' '{print $3}' | xargs
            ;;
        p99_response)
            sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$report" | grep "| \*\*P99 Response Time\*\* |" | awk -F'|' '{print $3}' | xargs
            ;;
        duration)
            sed -n '/## Performance Metrics/,/## Resource Usage Metrics/p' "$report" | grep "| \*\*Test Duration\*\* |" | awk -F'|' '{print $3}' | sed 's/s//' | xargs
            ;;
        throughput)
            grep "Request Throughput" "$report" | sed 's/.*Request Throughput:\*\* //' | sed 's/ requests.*$//' | xargs
            ;;
        success_rate)
            grep "Success Rate" "$report" | sed 's/.*Success Rate:\*\* //' | sed 's/%.*$//' | xargs
            ;;
        avg_cpu)
            sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$report" | grep "| \*\*CPU Usage\*\* |" | awk -F'|' '{print $3}' | sed 's/%//' | xargs
            ;;
        peak_cpu)
            sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$report" | grep "| \*\*CPU Usage\*\* |" | awk -F'|' '{print $4}' | sed 's/%//' | xargs
            ;;
        avg_mem)
            sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$report" | grep "| \*\*Memory Usage\*\* |" | awk -F'|' '{print $3}' | sed 's/%//' | xargs
            ;;
        peak_mem)
            sed -n '/### Overall Resource Usage/,/### Resource Usage by Test State/p' "$report" | grep "| \*\*Memory Usage\*\* |" | awk -F'|' '{print $4}' | sed 's/%//' | xargs
            ;;
    esac
}

# Extract all metrics
GO_TOTAL=$(extract_metric "$GO_REPORT" total_requests)
GO_FAILED=$(extract_metric "$GO_REPORT" failed_requests)
GO_AVG_RESP=$(extract_metric "$GO_REPORT" avg_response)
GO_P95=$(extract_metric "$GO_REPORT" p95_response)
GO_P99=$(extract_metric "$GO_REPORT" p99_response)
GO_DURATION=$(extract_metric "$GO_REPORT" duration)
GO_THROUGHPUT=$(extract_metric "$GO_REPORT" throughput)
GO_SUCCESS_RATE=$(extract_metric "$GO_REPORT" success_rate)
GO_AVG_CPU=$(extract_metric "$GO_REPORT" avg_cpu)
GO_PEAK_CPU=$(extract_metric "$GO_REPORT" peak_cpu)
GO_AVG_MEM=$(extract_metric "$GO_REPORT" avg_mem)
GO_PEAK_MEM=$(extract_metric "$GO_REPORT" peak_mem)

TS_TOTAL=$(extract_metric "$TS_REPORT" total_requests)
TS_FAILED=$(extract_metric "$TS_REPORT" failed_requests)
TS_AVG_RESP=$(extract_metric "$TS_REPORT" avg_response)
TS_P95=$(extract_metric "$TS_REPORT" p95_response)
TS_P99=$(extract_metric "$TS_REPORT" p99_response)
TS_DURATION=$(extract_metric "$TS_REPORT" duration)
TS_THROUGHPUT=$(extract_metric "$TS_REPORT" throughput)
TS_SUCCESS_RATE=$(extract_metric "$TS_REPORT" success_rate)
TS_AVG_CPU=$(extract_metric "$TS_REPORT" avg_cpu)
TS_PEAK_CPU=$(extract_metric "$TS_REPORT" peak_cpu)
TS_AVG_MEM=$(extract_metric "$TS_REPORT" avg_mem)
TS_PEAK_MEM=$(extract_metric "$TS_REPORT" peak_mem)

ELYSIA_TOTAL=$(extract_metric "$ELYSIA_REPORT" total_requests)
ELYSIA_FAILED=$(extract_metric "$ELYSIA_REPORT" failed_requests)
ELYSIA_AVG_RESP=$(extract_metric "$ELYSIA_REPORT" avg_response)
ELYSIA_P95=$(extract_metric "$ELYSIA_REPORT" p95_response)
ELYSIA_P99=$(extract_metric "$ELYSIA_REPORT" p99_response)
ELYSIA_DURATION=$(extract_metric "$ELYSIA_REPORT" duration)
ELYSIA_THROUGHPUT=$(extract_metric "$ELYSIA_REPORT" throughput)
ELYSIA_SUCCESS_RATE=$(extract_metric "$ELYSIA_REPORT" success_rate)
ELYSIA_AVG_CPU=$(extract_metric "$ELYSIA_REPORT" avg_cpu)
ELYSIA_PEAK_CPU=$(extract_metric "$ELYSIA_REPORT" peak_cpu)
ELYSIA_AVG_MEM=$(extract_metric "$ELYSIA_REPORT" avg_mem)
ELYSIA_PEAK_MEM=$(extract_metric "$ELYSIA_REPORT" peak_mem)

# Generate comparison document
cat > "$COMPARISON_FILE" << 'EOF'
# Performance Comparison Report - All Three Applications

**Generated:** $(date '+%Y-%m-%d %H:%M:%S')  
**Applications Compared:**
- Go (Gin framework)
- TypeScript/Express (Bun runtime)
- TypeScript/Elysia (Bun runtime)

**Source Reports:**
- Go: $(basename "$GO_REPORT")
- TypeScript/Express: $(basename "$TS_REPORT")
- TypeScript/Elysia: $(basename "$ELYSIA_REPORT")

---

## Executive Summary

This report compares the performance of three different implementations of the same application:

1. **Go Application** - High-performance compiled binary using Gin framework
2. **TypeScript/Express** - Traditional Node.js-style app running on Bun
3. **TypeScript/Elysia** - Modern framework optimized specifically for Bun

All applications implement identical functionality and were tested under the same conditions for fair comparison.

---

## Performance Metrics Comparison

### Request Processing

| Metric | Go | TS/Express | TS/Elysia | Best |
|--------|----|-----------|-----------EOF
cat >> "$COMPARISON_FILE" << EOF
|------|
| **Total Requests** | $GO_TOTAL | $TS_TOTAL | $ELYSIA_TOTAL | $(echo -e "$GO_TOTAL\t$TS_TOTAL\t$ELYSIA_TOTAL" | awk '{if($1>$2 && $1>$3) print "Go"; else if($2>$1 && $2>$3) print "Express"; else if($3>$1 && $3>$2) print "Elysia"; else print "Tie"}') |
| **Failed Requests** | $GO_FAILED | $TS_FAILED | $ELYSIA_FAILED | - |
| **Success Rate** | ${GO_SUCCESS_RATE}% | ${TS_SUCCESS_RATE}% | ${ELYSIA_SUCCESS_RATE}% | $(echo -e "$GO_SUCCESS_RATE\t$TS_SUCCESS_RATE\t$ELYSIA_SUCCESS_RATE" | awk '{if($1>$2 && $1>$3) print "Go"; else if($2>$1 && $2>$3) print "Express"; else if($3>$1 && $3>$2) print "Elysia"; else print "Tie"}') |
| **Throughput** | ${GO_THROUGHPUT} req/s | ${TS_THROUGHPUT} req/s | ${ELYSIA_THROUGHPUT} req/s | $(echo -e "$GO_THROUGHPUT\t$TS_THROUGHPUT\t$ELYSIA_THROUGHPUT" | awk '{if($1>$2 && $1>$3) print "Go"; else if($2>$1 && $2>$3) print "Express"; else if($3>$1 && $3>$2) print "Elysia"; else print "Tie"}') |
| **Test Duration** | ${GO_DURATION}s | ${TS_DURATION}s | ${ELYSIA_DURATION}s | - |

### Response Times

| Metric | Go | TS/Express | TS/Elysia | Best |
|--------|----|-----------|-----------|----|
| **Average Response** | $GO_AVG_RESP | $TS_AVG_RESP | $ELYSIA_AVG_RESP | - |
| **P95 Response** | $GO_P95 | $TS_P95 | $ELYSIA_P95 | - |
| **P99 Response** | $GO_P99 | $TS_P99 | $ELYSIA_P99 | - |

---

## Resource Usage Comparison

### CPU Usage

| Metric | Go | TS/Express | TS/Elysia | Most Efficient |
|--------|----|-----------|-----------| --------------|
| **Average CPU** | ${GO_AVG_CPU}% | ${TS_AVG_CPU}% | ${ELYSIA_AVG_CPU}% | $(echo -e "$GO_AVG_CPU\t$TS_AVG_CPU\t$ELYSIA_AVG_CPU" | awk '{if($1<$2 && $1<$3) print "Go"; else if($2<$1 && $2<$3) print "Express"; else if($3<$1 && $3<$2) print "Elysia"; else print "Tie"}') |
| **Peak CPU** | ${GO_PEAK_CPU}% | ${TS_PEAK_CPU}% | ${ELYSIA_PEAK_CPU}% | $(echo -e "$GO_PEAK_CPU\t$TS_PEAK_CPU\t$ELYSIA_PEAK_CPU" | awk '{if($1<$2 && $1<$3) print "Go"; else if($2<$1 && $2<$3) print "Express"; else if($3<$1 && $3<$2) print "Elysia"; else print "Tie"}') |

### Memory Usage

| Metric | Go | TS/Express | TS/Elysia | Most Efficient |
|--------|----|-----------|-----------| --------------|
| **Average Memory** | ${GO_AVG_MEM}% | ${TS_AVG_MEM}% | ${ELYSIA_AVG_MEM}% | $(echo -e "$GO_AVG_MEM\t$TS_AVG_MEM\t$ELYSIA_AVG_MEM" | awk '{if($1<$2 && $1<$3) print "Go"; else if($2<$1 && $2<$3) print "Express"; else if($3<$1 && $3<$2) print "Elysia"; else print "Tie"}') |
| **Peak Memory** | ${GO_PEAK_MEM}% | ${TS_PEAK_MEM}% | ${ELYSIA_PEAK_MEM}% | $(echo -e "$GO_PEAK_MEM\t$TS_PEAK_MEM\t$ELYSIA_PEAK_MEM" | awk '{if($1<$2 && $1<$3) print "Go"; else if($2<$1 && $2<$3) print "Express"; else if($3<$1 && $3<$2) print "Elysia"; else print "Tie"}') |

---

## Key Findings

### Performance Characteristics

**Go Application:**
- Native compiled performance
- Excellent concurrency with goroutines
- Low memory footprint
- Fast startup time

**TypeScript/Express:**
- Traditional Node.js-style framework
- Good ecosystem compatibility
- Running on Bun for improved performance
- Mature middleware system

**TypeScript/Elysia:**
- Modern framework built for Bun
- Optimized for performance
- Native TypeScript support
- Clean, declarative API

### Resource Efficiency

- **CPU Efficiency:** Lower is better (more efficient use of CPU resources)
- **Memory Efficiency:** Lower is better (more efficient memory usage)
- **Throughput:** Higher is better (more requests processed per second)

---

## Recommendations

### Use Go When:
- Maximum performance is critical
- Low resource usage is important
- You need excellent concurrency handling
- Fast startup times are required

### Use TypeScript/Express When:
- Team is familiar with Express.js
- Need compatibility with existing Express middleware
- Want balance between performance and familiarity
- Migrating from Node.js to Bun

### Use TypeScript/Elysia When:
- Want best performance from TypeScript/Bun
- Building new applications from scratch
- Value modern, clean API design
- Need native TypeScript support

---

## Test Environment

- **Load Test Tool:** K6
- **Test Duration:** ~5 minutes per application
- **Load Pattern:** Ramp up to 100 VUs over 5 stages
- **Database:** PostgreSQL 15
- **Monitoring:** Docker Stats API (1-second intervals)
- **Test Endpoint:** POST /run (data import operation)

---

## Conclusion

All three applications successfully handled the test load. The choice between them depends on:
- **Performance requirements:** How critical is raw speed?
- **Team expertise:** What languages/frameworks does your team know?
- **Ecosystem needs:** What libraries and tools do you need?
- **Development speed:** How quickly do you need to deliver?

Each implementation has its strengths and is suitable for different use cases.

---

**Generated:** $(date '+%Y-%m-%d %H:%M:%S')  
**Report File:** $COMPARISON_FILE

EOF

echo "" >&2
echo "✓ Comparison file created: $COMPARISON_FILE" >&2

