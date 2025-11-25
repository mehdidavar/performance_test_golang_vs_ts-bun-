#!/bin/bash

# Performance Report Generator
# Generates separate detailed reports for each application

set -e

REPORT_DIR="reports"
PROMETHEUS_URL=${PROMETHEUS_URL:-"http://prometheus:9090/api/v1/write"}

# Create reports directory
mkdir -p "$REPORT_DIR"

# Container names
GO_APP_CONTAINER="test_performance_app"
TS_APP_CONTAINER="test_performance_ts_app"
TS_ELYSIA_APP_CONTAINER="test_performance_ts_elysia_app"
POSTGRES_CONTAINER="test_performance_postgres"

# Database credentials
DB_USER=${POSTGRES_USER:-test_perf_user}
DB_PASSWORD=${POSTGRES_PASSWORD:-test_perf_pass}
DB_NAME=${POSTGRES_DB:-test_performance}

# Quick test mode (for validation)
QUICK_TEST_MODE=${QUICK_TEST_MODE:-"false"}
QUICK_TEST_REQUESTS=${QUICK_TEST_REQUESTS:-5}
QUICK_TEST_DURATION=${QUICK_TEST_DURATION:-30}

# Function to clear database
clear_database() {
    echo "Clearing database to ensure fresh state..." >&2
    
    # Check if postgres container is running
    if ! docker ps --format '{{.Names}}' | grep -q "^${POSTGRES_CONTAINER}$"; then
        echo "⚠ Warning: PostgreSQL container is not running. Skipping database clear." >&2
        return 0
    fi
    
    # Clear all tables
    if docker compose exec -T postgres psql -U "$DB_USER" -d "$DB_NAME" -c "TRUNCATE vehicles, sellers, leads, deals CASCADE;" >/dev/null 2>&1; then
        echo "✓ Database cleared successfully" >&2
        # Wait a moment for cleanup to complete
        sleep 1
        return 0
    else
        echo "⚠ Warning: Could not clear database. Trying alternative method..." >&2
        # Try alternative: delete all records
        docker compose exec -T postgres psql -U "$DB_USER" -d "$DB_NAME" -c "DELETE FROM deals; DELETE FROM leads; DELETE FROM sellers; DELETE FROM vehicles;" >/dev/null 2>&1 || true
        sleep 1
        return 0
    fi
}

# Function to get detailed resource stats by state
get_resource_stats_by_state() {
    local stats_file=$1
    local total_duration=$2
    
    if [ ! -f "$stats_file" ] || [ ! -s "$stats_file" ] || [ "$total_duration" -le 0 ]; then
        echo "0.00|0.00|0.00|0.00|0.00|0.00|0.00|0.00"
        return
    fi
    
    # Calculate state boundaries (assuming 5 stages: ramp-up1, ramp-up2, peak, ramp-down1, ramp-down2)
    local stage1_end=$((total_duration / 5))
    local stage2_end=$((total_duration * 2 / 5))
    local stage3_end=$((total_duration * 3 / 5))
    local stage4_end=$((total_duration * 4 / 5))
    
    # Parse stats by time ranges (time is in seconds elapsed)
    tail -n +2 "$stats_file" | awk -F',' -v s1="$stage1_end" -v s2="$stage2_end" -v s3="$stage3_end" -v s4="$stage4_end" '
    BEGIN {
        ramp1_cpu_sum=0; ramp1_cpu_count=0; ramp1_mem_sum=0; ramp1_mem_count=0
        ramp2_cpu_sum=0; ramp2_cpu_count=0; ramp2_mem_sum=0; ramp2_mem_count=0
        peak_cpu_sum=0; peak_cpu_count=0; peak_mem_sum=0; peak_mem_count=0
        ramp3_cpu_sum=0; ramp3_cpu_count=0; ramp3_mem_sum=0; ramp3_mem_count=0
        ramp4_cpu_sum=0; ramp4_cpu_count=0; ramp4_mem_sum=0; ramp4_mem_count=0
    }
    {
        time = $1 + 0  # Ensure numeric
        cpu = $2; gsub(/%/, "", cpu); cpu = cpu + 0
        mem = $4; gsub(/%/, "", mem); mem = mem + 0  # Changed from $5 to $4 since we removed MemLimit
        
        if (cpu != "" && cpu != "0.00" && cpu != "N/A") {
            if (time < s1) {
                ramp1_cpu_sum += cpu; ramp1_cpu_count++
            } else if (time < s2) {
                ramp2_cpu_sum += cpu; ramp2_cpu_count++
            } else if (time < s3) {
                peak_cpu_sum += cpu; peak_cpu_count++
            } else if (time < s4) {
                ramp3_cpu_sum += cpu; ramp3_cpu_count++
            } else {
                ramp4_cpu_sum += cpu; ramp4_cpu_count++
            }
        }
        
        if (mem != "" && mem != "0.00" && mem != "N/A") {
            if (time < s1) {
                ramp1_mem_sum += mem; ramp1_mem_count++
            } else if (time < s2) {
                ramp2_mem_sum += mem; ramp2_mem_count++
            } else if (time < s3) {
                peak_mem_sum += mem; peak_mem_count++
            } else if (time < s4) {
                ramp3_mem_sum += mem; ramp3_mem_count++
            } else {
                ramp4_mem_sum += mem; ramp4_mem_count++
            }
        }
    }
    END {
        ramp1_cpu = (ramp1_cpu_count > 0) ? ramp1_cpu_sum / ramp1_cpu_count : 0
        ramp1_mem = (ramp1_mem_count > 0) ? ramp1_mem_sum / ramp1_mem_count : 0
        ramp2_cpu = (ramp2_cpu_count > 0) ? ramp2_cpu_sum / ramp2_cpu_count : 0
        ramp2_mem = (ramp2_mem_count > 0) ? ramp2_mem_sum / ramp2_mem_count : 0
        peak_cpu = (peak_cpu_count > 0) ? peak_cpu_sum / peak_cpu_count : 0
        peak_mem = (peak_mem_count > 0) ? peak_mem_sum / peak_mem_count : 0
        ramp3_cpu = (ramp3_cpu_count > 0) ? ramp3_cpu_sum / ramp3_cpu_count : 0
        ramp3_mem = (ramp3_mem_count > 0) ? ramp3_mem_sum / ramp3_mem_count : 0
        ramp4_cpu = (ramp4_cpu_count > 0) ? ramp4_cpu_sum / ramp4_cpu_count : 0
        ramp4_mem = (ramp4_mem_count > 0) ? ramp4_mem_sum / ramp4_mem_count : 0
        
        printf "%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f", ramp1_cpu, ramp1_mem, ramp2_cpu, ramp2_mem, peak_cpu, peak_mem, ramp3_cpu, ramp3_mem
    }'
}

# Function to collect Docker stats
collect_stats() {
    local container=$1
    local duration=$2
    local output_file=$3
    
    echo "Collecting resource stats for $container for ${duration}s..." >&2
    
    # Start stats collection in background
    (
        echo "Time,CPU%,MemUsage,Mem%,NetIO,BlockIO" > "$output_file"
        start_time=$(date +%s)
        end_time=$((start_time + duration + 10))  # Add 10 seconds buffer
        iteration=0
        while [ $(date +%s) -lt $end_time ]; do
            current_time=$(date +%s)
            elapsed=$((current_time - start_time))
            # Try to get stats, with retry
            if docker stats "$container" --no-stream --format "$elapsed,{{.CPUPerc}},{{.MemUsage}},{{.MemPerc}},{{.NetIO}},{{.BlockIO}}" >> "$output_file" 2>/dev/null; then
                iteration=$((iteration + 1))
            else
                # If container not found, wait a bit and retry
                sleep 2
            fi
            sleep 1
        done
        echo "Collected $iteration stats samples" >&2
    ) &
    STATS_PID=$!
    echo $STATS_PID
}

# Function to get average stats
get_average_stats() {
    local stats_file=$1
    if [ ! -f "$stats_file" ] || [ ! -s "$stats_file" ]; then
        echo "N/A,N/A,N/A"
        return
    fi
    
    # Skip header and calculate averages
    tail -n +2 "$stats_file" | awk -F',' '{
        cpu = $2; gsub(/%/, "", cpu)
        mem = $4; gsub(/%/, "", mem)  # Changed from $5 to $4 since we removed MemLimit
        if (cpu != "" && cpu != "0.00" && cpu != "N/A") { cpu_sum += cpu; cpu_count++ }
        if (mem != "" && mem != "0.00" && mem != "N/A") { mem_sum += mem; mem_count++ }
    } END {
        avg_cpu = (cpu_count > 0) ? cpu_sum / cpu_count : 0
        avg_mem = (mem_count > 0) ? mem_sum / mem_count : 0
        printf "%.2f,%.2f,%d", avg_cpu, avg_mem, cpu_count
    }'
}

# Function to get peak stats
get_peak_stats() {
    local stats_file=$1
    if [ ! -f "$stats_file" ] || [ ! -s "$stats_file" ]; then
        echo "0.00,0.00"
        return
    fi
    
    tail -n +2 "$stats_file" | awk -F',' 'BEGIN { max_cpu=0; max_mem=0 } {
        cpu = $2; gsub(/%/, "", cpu)
        mem = $4; gsub(/%/, "", mem)  # Changed from $5 to $4 since we removed MemLimit
        if (cpu != "" && cpu != "N/A" && cpu != "0.00" && cpu > max_cpu) max_cpu = cpu
        if (mem != "" && mem != "N/A" && mem != "0.00" && mem > max_mem) max_mem = mem
    } END {
        printf "%.2f,%.2f", max_cpu, max_mem
    }'
}

# Function to run test and collect metrics
run_test_with_monitoring() {
    local app_type=$1
    local container=$2
    local quick_mode=${3:-false}
    
    # Set test duration based on mode
    if [ "$quick_mode" = "true" ]; then
        local test_duration=$QUICK_TEST_DURATION
        echo "Running QUICK TEST mode: ${QUICK_TEST_REQUESTS} requests, ${test_duration}s duration" >&2
    else
    local test_duration=300  # 5 minutes default
        echo "Running FULL TEST mode: 5 minutes duration" >&2
    fi
    
    echo "" >&2
    echo "==========================================" >&2
    echo "Testing $app_type Application" >&2
    echo "==========================================" >&2
    
    # Create temp files for stats
    STATS_FILE=$(mktemp)
    K6_OUTPUT_FILE=$(mktemp)
    
    # Start stats collection
    STATS_PID=$(collect_stats "$container" "$test_duration" "$STATS_FILE")
    
    # Run K6 test
    echo "Starting K6 performance test..." >&2
    START_TIME=$(date +%s)
    
    # Build docker compose command
    if [ "$app_type" = "Go" ]; then
        if [ "$quick_mode" = "true" ]; then
        docker compose run --rm \
            --entrypoint k6 \
            -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
                -e QUICK_TEST=true \
                -e TOTAL_REQUESTS="$QUICK_TEST_REQUESTS" \
                -e CONCURRENT_USERS=1 \
            k6 \
            run \
            --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
            /scripts/test-go-app.js > "$K6_OUTPUT_FILE" 2>&1 || true
    else
            docker compose run --rm \
                --entrypoint k6 \
                -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
                k6 \
                run \
                --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
                /scripts/test-go-app.js > "$K6_OUTPUT_FILE" 2>&1 || true
        fi
    elif [ "$app_type" = "TypeScript-Elysia" ]; then
        if [ "$quick_mode" = "true" ]; then
            docker compose run --rm \
                --entrypoint k6 \
                -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
                -e QUICK_TEST=true \
                -e TOTAL_REQUESTS="$QUICK_TEST_REQUESTS" \
                -e CONCURRENT_USERS=1 \
                k6 \
                run \
                --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
                /scripts/test-ts-elysia-app.js > "$K6_OUTPUT_FILE" 2>&1 || true
        else
            docker compose run --rm \
                --entrypoint k6 \
                -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
                k6 \
                run \
                --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
                /scripts/test-ts-elysia-app.js > "$K6_OUTPUT_FILE" 2>&1 || true
        fi
    else
        if [ "$quick_mode" = "true" ]; then
            docker compose run --rm \
                --entrypoint k6 \
                -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
                -e QUICK_TEST=true \
                -e TOTAL_REQUESTS="$QUICK_TEST_REQUESTS" \
                -e CONCURRENT_USERS=1 \
                k6 \
                run \
                --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
                /scripts/test-ts-app.js > "$K6_OUTPUT_FILE" 2>&1 || true
        else
        docker compose run --rm \
            --entrypoint k6 \
            -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
            k6 \
            run \
            --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
            /scripts/test-ts-app.js > "$K6_OUTPUT_FILE" 2>&1 || true
        fi
    fi
    
    END_TIME=$(date +%s)
    ACTUAL_DURATION=$((END_TIME - START_TIME))
    
    # Wait for stats collection to finish
    wait $STATS_PID 2>/dev/null || true
    
    # Debug: Check if stats file has data
    if [ -f "$STATS_FILE" ]; then
        STATS_LINES=$(wc -l < "$STATS_FILE" | tr -d ' ')
        echo "Stats file has $STATS_LINES lines" >&2
        if [ "$STATS_LINES" -lt 2 ]; then
            echo "Warning: Stats file has insufficient data" >&2
            echo "First few lines of stats file:" >&2
            head -5 "$STATS_FILE" >&2 || true
        else
            echo "Sample stats data (first 3 lines):" >&2
            head -3 "$STATS_FILE" >&2 || true
        fi
    else
        echo "Warning: Stats file not found" >&2
    fi
    
    # Check if container exists and is running
    if ! docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
        echo "Warning: Container $container is not running" >&2
    fi
    
    # Parse K6 results - improved parsing
    # K6 output format: metric_name.........: value1 value2 value3 ...
    # Example: http_reqs.................: 386   7.94953/s
    #          http_req_duration.........: avg=159.46ms min=44.75ms ... p(95)=304.13ms p(99)=371.51ms
    
    # Save K6 output for debugging (optional, can be removed later)
    K6_DEBUG_FILE="${REPORT_DIR}/k6_output_${app_type}_$(date +%s).txt"
    cp "$K6_OUTPUT_FILE" "$K6_DEBUG_FILE" 2>/dev/null || true
    echo "K6 output saved to: $K6_DEBUG_FILE (for debugging)" >&2
    
    # Parse total requests - try multiple formats
    # Format 1: From summary section "Total Requests: 5"
    TOTAL_REQUESTS=$(grep -E 'Total Requests:' "$K6_OUTPUT_FILE" | grep -oE '[0-9]+' | head -1 || echo "0")
    
    # Format 2: From K6 standard output "http_reqs.................: 386   7.94953/s"
    if [ "$TOTAL_REQUESTS" = "0" ]; then
        TOTAL_REQUESTS=$(grep -E '^[[:space:]]*http_reqs' "$K6_OUTPUT_FILE" | awk -F':' '{print $2}' | awk '{print $1}' | grep -oE '[0-9]+' | head -1 || echo "0")
    fi
    
    # Format 3: Alternative K6 format
    if [ "$TOTAL_REQUESTS" = "0" ]; then
        TOTAL_REQUESTS=$(grep -E 'http_reqs.*:' "$K6_OUTPUT_FILE" | awk '{print $2}' | grep -oE '[0-9]+' | head -1 || echo "0")
    fi
    
    # Parse failed rate - format: http_req_failed...........: 0.00% ✓ 0.00%
    FAILED_RATE=$(grep -E '^[[:space:]]*http_req_failed' "$K6_OUTPUT_FILE" | awk -F':' '{print $2}' | awk '{print $1}' | grep -oE '[0-9]+\.[0-9]+%' | head -1 || echo "0.00%")
    if [ "$FAILED_RATE" = "0.00%" ] || [ -z "$FAILED_RATE" ]; then
        FAILED_RATE=$(grep -E 'http_req_failed.*:' "$K6_OUTPUT_FILE" | awk '{print $2}' | grep -oE '[0-9]+\.[0-9]+%' | head -1 || echo "0.00%")
    fi
    if [ "$FAILED_RATE" = "0.00%" ] || [ -z "$FAILED_RATE" ]; then
        FAILED_RATE=$(grep -E 'Failed Requests:' "$K6_OUTPUT_FILE" | grep -oE '[0-9]+\.[0-9]+%' | head -1 || echo "0.00%")
    fi
    
    # Parse response times from K6 output
    # Try format 1: From custom summary section (our test scripts)
    # Format: "Average Response Time: 79.19ms"
    AVG_RESPONSE_TIME=$(grep -E 'Average Response Time:' "$K6_OUTPUT_FILE" | grep -oE '[0-9]+\.[0-9]+ms' | head -1 | sed 's/ms//' || echo "N/A")
    if [ "$AVG_RESPONSE_TIME" = "N/A" ] || [ -z "$AVG_RESPONSE_TIME" ]; then
        AVG_RESPONSE_TIME=$(grep -E 'Average Response Time:' "$K6_OUTPUT_FILE" | grep -oE '[0-9]+\.[0-9]+' | head -1 || echo "N/A")
    fi
    
    P95_RESPONSE_TIME=$(grep -E 'P95 Response Time:' "$K6_OUTPUT_FILE" | grep -oE '[0-9]+\.[0-9]+ms' | head -1 | sed 's/ms//' || echo "N/A")
    if [ "$P95_RESPONSE_TIME" = "N/A" ] || [ -z "$P95_RESPONSE_TIME" ]; then
        P95_RESPONSE_TIME=$(grep -E 'P95 Response Time:' "$K6_OUTPUT_FILE" | grep -oE '[0-9]+\.[0-9]+' | head -1 || echo "N/A")
    fi
    
    P99_RESPONSE_TIME=$(grep -E 'P99 Response Time:' "$K6_OUTPUT_FILE" | grep -oE '[0-9]+\.[0-9]+ms' | head -1 | sed 's/ms//' || echo "N/A")
    if [ "$P99_RESPONSE_TIME" = "N/A" ] || [ -z "$P99_RESPONSE_TIME" ]; then
        P99_RESPONSE_TIME=$(grep -E 'P99 Response Time:' "$K6_OUTPUT_FILE" | grep -oE '[0-9]+\.[0-9]+' | head -1 || echo "N/A")
    fi
    
    # Try format 2: From K6 standard output "http_req_duration.........: avg=159.46ms ... p(95)=304.13ms p(99)=371.51ms"
    if [ "$AVG_RESPONSE_TIME" = "N/A" ] || [ -z "$AVG_RESPONSE_TIME" ]; then
        HTTP_REQ_DURATION_LINE=$(grep -E '^[[:space:]]*http_req_duration' "$K6_OUTPUT_FILE" | head -1)
        if [ -n "$HTTP_REQ_DURATION_LINE" ]; then
            AVG_RESPONSE_TIME=$(echo "$HTTP_REQ_DURATION_LINE" | grep -oE 'avg=[0-9]+\.[0-9]+ms' | sed 's/avg=\([0-9.]*\)ms/\1/' || echo "N/A")
            P95_RESPONSE_TIME=$(echo "$HTTP_REQ_DURATION_LINE" | grep -oE 'p\(95\)=[0-9]+\.[0-9]+ms' | sed 's/p(95)=\([0-9.]*\)ms/\1/' || echo "N/A")
            P99_RESPONSE_TIME=$(echo "$HTTP_REQ_DURATION_LINE" | grep -oE 'p\(99\)=[0-9]+\.[0-9]+ms' | sed 's/p(99)=\([0-9.]*\)ms/\1/' || echo "N/A")
        fi
    fi
    
    # Format response times (add ms suffix if not present, handle 0.00 as N/A for P99)
    if [ "$AVG_RESPONSE_TIME" != "N/A" ] && [ -n "$AVG_RESPONSE_TIME" ] && [ "$AVG_RESPONSE_TIME" != "0.00" ]; then
        # Remove ms if already present, then add it
        AVG_RESPONSE_TIME=$(echo "$AVG_RESPONSE_TIME" | sed 's/ms$//')
        AVG_RESPONSE_TIME="${AVG_RESPONSE_TIME}ms"
    else
        AVG_RESPONSE_TIME="N/A"
    fi
    
    if [ "$P95_RESPONSE_TIME" != "N/A" ] && [ -n "$P95_RESPONSE_TIME" ] && [ "$P95_RESPONSE_TIME" != "0.00" ]; then
        P95_RESPONSE_TIME=$(echo "$P95_RESPONSE_TIME" | sed 's/ms$//')
        P95_RESPONSE_TIME="${P95_RESPONSE_TIME}ms"
    else
        P95_RESPONSE_TIME="N/A"
    fi
    
    # P99 might be 0.00 if there aren't enough requests, show as N/A in that case
    if [ "$P99_RESPONSE_TIME" != "N/A" ] && [ -n "$P99_RESPONSE_TIME" ] && [ "$P99_RESPONSE_TIME" != "0.00" ]; then
        P99_RESPONSE_TIME=$(echo "$P99_RESPONSE_TIME" | sed 's/ms$//')
        P99_RESPONSE_TIME="${P99_RESPONSE_TIME}ms"
    else
        P99_RESPONSE_TIME="N/A"
    fi
    
    # Debug output
    echo "Parsed metrics:" >&2
    echo "  Total Requests: $TOTAL_REQUESTS" >&2
    echo "  Failed Rate: $FAILED_RATE" >&2
    echo "  Avg Response: $AVG_RESPONSE_TIME" >&2
    echo "  P95 Response: $P95_RESPONSE_TIME" >&2
    echo "  P99 Response: $P99_RESPONSE_TIME" >&2
    
    # Show what we found in the summary section
    SUMMARY_SECTION=$(grep -A 10 "Performance Test Summary" "$K6_OUTPUT_FILE" | head -10 || echo "")
    if [ -n "$SUMMARY_SECTION" ]; then
        echo "  Found summary section in K6 output" >&2
    else
        echo "  WARNING: Could not find summary section in K6 output" >&2
    fi
    
    FAILED_REQUESTS="$FAILED_RATE"
    
    # Get resource stats
    AVG_STATS=$(get_average_stats "$STATS_FILE")
    PEAK_STATS=$(get_peak_stats "$STATS_FILE")
    STATE_STATS=$(get_resource_stats_by_state "$STATS_FILE" "$ACTUAL_DURATION")
    
    echo "AVG_STATS: $AVG_STATS" >&2
    echo "PEAK_STATS: $PEAK_STATS" >&2
    
    AVG_CPU=$(echo "$AVG_STATS" | cut -d',' -f1)
    AVG_MEM=$(echo "$AVG_STATS" | cut -d',' -f2)
    PEAK_CPU=$(echo "$PEAK_STATS" | cut -d',' -f1)
    PEAK_MEM=$(echo "$PEAK_STATS" | cut -d',' -f2)
    
    # If stats are 0, try to get current stats as fallback
    if [ "$AVG_CPU" = "0.00" ] || [ "$AVG_CPU" = "N/A" ]; then
        echo "Warning: No CPU stats collected, trying fallback..." >&2
        CURRENT_CPU=$(docker stats "$container" --no-stream --format "{{.CPUPerc}}" 2>/dev/null | sed 's/%//' || echo "0.00")
        if [ "$CURRENT_CPU" != "0.00" ] && [ "$CURRENT_CPU" != "" ]; then
            AVG_CPU="$CURRENT_CPU"
            PEAK_CPU="$CURRENT_CPU"
        fi
    fi
    
    if [ "$AVG_MEM" = "0.00" ] || [ "$AVG_MEM" = "N/A" ]; then
        echo "Warning: No memory stats collected, trying fallback..." >&2
        CURRENT_MEM=$(docker stats "$container" --no-stream --format "{{.MemPerc}}" 2>/dev/null | sed 's/%//' || echo "0.00")
        if [ "$CURRENT_MEM" != "0.00" ] && [ "$CURRENT_MEM" != "" ]; then
            AVG_MEM="$CURRENT_MEM"
            PEAK_MEM="$CURRENT_MEM"
        fi
    fi
    
    # Parse state stats
    RAMP1_CPU=$(echo "$STATE_STATS" | cut -d'|' -f1)
    RAMP1_MEM=$(echo "$STATE_STATS" | cut -d'|' -f2)
    RAMP2_CPU=$(echo "$STATE_STATS" | cut -d'|' -f3)
    RAMP2_MEM=$(echo "$STATE_STATS" | cut -d'|' -f4)
    PEAK_STATE_CPU=$(echo "$STATE_STATS" | cut -d'|' -f5)
    PEAK_STATE_MEM=$(echo "$STATE_STATS" | cut -d'|' -f6)
    RAMP3_CPU=$(echo "$STATE_STATS" | cut -d'|' -f7)
    RAMP3_MEM=$(echo "$STATE_STATS" | cut -d'|' -f8)
    
    # Get container memory limit
    MEM_LIMIT=$(docker inspect "$container" --format='{{.HostConfig.Memory}}' 2>/dev/null || echo "N/A")
    if [ "$MEM_LIMIT" != "N/A" ] && [ "$MEM_LIMIT" != "0" ]; then
        MEM_LIMIT_MB=$((MEM_LIMIT / 1024 / 1024))
    else
        MEM_LIMIT_MB="N/A"
    fi
    
    # Return results as string (extended with state stats)
    echo "$TOTAL_REQUESTS|$FAILED_REQUESTS|$AVG_RESPONSE_TIME|$P95_RESPONSE_TIME|$P99_RESPONSE_TIME|$AVG_CPU|$AVG_MEM|$PEAK_CPU|$PEAK_MEM|$MEM_LIMIT_MB|$ACTUAL_DURATION|$RAMP1_CPU|$RAMP1_MEM|$RAMP2_CPU|$RAMP2_MEM|$PEAK_STATE_CPU|$PEAK_STATE_MEM|$RAMP3_CPU|$RAMP3_MEM"
    
    # Cleanup temp files (keep K6 debug file for troubleshooting)
    rm -f "$STATS_FILE"
    # Keep K6_OUTPUT_FILE for now, will be cleaned up after report generation
}

# Function to verify report generation works
verify_report_generation() {
    local app_type=$1
    local container=$2
    
    echo "" >&2
    echo "==========================================" >&2
    echo "Running QUICK TEST to verify report generation..." >&2
    echo "==========================================" >&2
    
    # Clear database before quick test
    clear_database
    
    # Run quick test
    local QUICK_RESULTS=$(run_test_with_monitoring "$app_type" "$container" "true")
    local QUICK_TOTAL=$(echo "$QUICK_RESULTS" | cut -d'|' -f1)
    local QUICK_AVG=$(echo "$QUICK_RESULTS" | cut -d'|' -f3)
    
    # Check if we got results - need at least requests and response time
    if [ "$QUICK_TOTAL" != "0" ] && [ "$QUICK_TOTAL" != "" ] && [ "$QUICK_TOTAL" != "N/A" ] && \
       [ "$QUICK_AVG" != "N/A" ] && [ -n "$QUICK_AVG" ]; then
        echo "✓ Quick test successful: $QUICK_TOTAL requests processed, avg response: $QUICK_AVG" >&2
        return 0
    else
        echo "✗ Quick test failed: No valid results" >&2
        echo "  Total Requests: $QUICK_TOTAL" >&2
        echo "  Avg Response: $QUICK_AVG" >&2
        return 1
    fi
}

# Function to generate report for a single app
generate_single_report() {
    local app_type=$1
    local container=$2
    local skip_quick_test=${3:-false}
    local app_name_lower=$(echo "$app_type" | tr '[:upper:]' '[:lower:]')
    local TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    local REPORT_FILE="${REPORT_DIR}/performance_report_${app_name_lower}_${TIMESTAMP}.md"
    
    echo "Generating report for $app_type application..." >&2
    
    # Clear database before test to ensure fresh state
    clear_database
    
    # Run quick test first to verify everything works (unless skipped)
    if [ "$skip_quick_test" != "true" ]; then
        if ! verify_report_generation "$app_type" "$container"; then
            echo "ERROR: Quick test failed. Aborting full test." >&2
            echo "Please check:" >&2
            echo "  1. Docker containers are running (docker compose ps)" >&2
            echo "  2. Applications are healthy" >&2
            echo "  3. Network connectivity" >&2
            exit 1
        fi
        echo "" >&2
        echo "✓ Quick test passed! Proceeding with full test..." >&2
        echo "Clearing database again before full test..." >&2
        clear_database
        echo "Waiting 10 seconds before starting full test..." >&2
        sleep 10
    fi
    
    # Run test and collect metrics
    RESULTS=$(run_test_with_monitoring "$app_type" "$container" "false")
    
    # Parse results
    TOTAL=$(echo "$RESULTS" | cut -d'|' -f1)
    FAILED=$(echo "$RESULTS" | cut -d'|' -f2)
    AVG_RESP=$(echo "$RESULTS" | cut -d'|' -f3)
    P95=$(echo "$RESULTS" | cut -d'|' -f4)
    P99=$(echo "$RESULTS" | cut -d'|' -f5)
    AVG_CPU=$(echo "$RESULTS" | cut -d'|' -f6)
    AVG_MEM=$(echo "$RESULTS" | cut -d'|' -f7)
    PEAK_CPU=$(echo "$RESULTS" | cut -d'|' -f8)
    PEAK_MEM=$(echo "$RESULTS" | cut -d'|' -f9)
    MEM_LIMIT=$(echo "$RESULTS" | cut -d'|' -f10)
    DURATION=$(echo "$RESULTS" | cut -d'|' -f11)
    RAMP1_CPU=$(echo "$RESULTS" | cut -d'|' -f12)
    RAMP1_MEM=$(echo "$RESULTS" | cut -d'|' -f13)
    RAMP2_CPU=$(echo "$RESULTS" | cut -d'|' -f14)
    RAMP2_MEM=$(echo "$RESULTS" | cut -d'|' -f15)
    PEAK_STATE_CPU=$(echo "$RESULTS" | cut -d'|' -f16)
    PEAK_STATE_MEM=$(echo "$RESULTS" | cut -d'|' -f17)
    RAMP3_CPU=$(echo "$RESULTS" | cut -d'|' -f18)
    RAMP3_MEM=$(echo "$RESULTS" | cut -d'|' -f19)
    
    # Generate report
cat > "$REPORT_FILE" << EOF
# Performance Test Report - $app_type Application

**Generated:** $(date '+%Y-%m-%d %H:%M:%S')  
**Application:** $app_type
**Test Duration:** ${DURATION}s (~$(($DURATION / 60)) minutes)

---

## Executive Summary

This report contains detailed performance and resource usage metrics for the **$app_type** application under load testing conditions.

### Test Configuration

- **Load Test Tool:** K6
- **Test Duration:** ${DURATION} seconds
- **Test Endpoint:** POST /run (data import endpoint)
- **Load Pattern:** Ramp up to 100 VUs over 5 stages
- **Resource Monitoring:** Docker Stats (collected every 1 second)

---

## Performance Metrics (K6 Results)

| Metric | Value |
|--------|-------|
| **Total Requests** | $TOTAL |
| **Failed Requests** | $FAILED |
| **Average Response Time** | $AVG_RESP |
| **P95 Response Time** | $P95 |
| **P99 Response Time** | $P99 |
| **Test Duration** | ${DURATION}s |

### Performance Analysis

- **Request Throughput:** $(awk "BEGIN {printf \"%.2f\", $TOTAL / $DURATION}" 2>/dev/null || echo "N/A") requests/second
- **Success Rate:** $(echo "$FAILED" | sed 's/%//' | awk '{printf "%.2f", 100 - $1}' 2>/dev/null || echo "N/A")%
- **Error Rate:** $FAILED

---

## Resource Usage Metrics

### Overall Resource Usage

| Resource | Average | Peak |
|----------|---------|------|
| **CPU Usage** | ${AVG_CPU}% | ${PEAK_CPU}% |
| **Memory Usage** | ${AVG_MEM}% | ${PEAK_MEM}% |
| **Memory Limit** | ${MEM_LIMIT} MB |

### Resource Usage by Test State

Resource usage was monitored throughout different phases of the load test:

| State | CPU Usage | Memory Usage | Description |
|-------|-----------|--------------|-------------|
| **Ramp Up (0-20%)** | ${RAMP1_CPU}% | ${RAMP1_MEM}% | Initial load increase phase |
| **Ramp Up (20-40%)** | ${RAMP2_CPU}% | ${RAMP2_MEM}% | Continued load increase |
| **Peak Load (40-60%)** | ${PEAK_STATE_CPU}% | ${PEAK_STATE_MEM}% | Maximum load phase |
| **Ramp Down (60-80%)** | ${RAMP3_CPU}% | ${RAMP3_MEM}% | Load decrease phase |

### Resource Usage Analysis

- **CPU Efficiency:** Average CPU usage of ${AVG_CPU}% indicates $(if [ "$(echo "$AVG_CPU" | cut -d'.' -f1)" -lt 50 ]; then echo "good"; else echo "high"; fi) resource utilization
- **Memory Efficiency:** Average memory usage of ${AVG_MEM}% shows $(if [ "$(echo "$AVG_MEM" | cut -d'.' -f1)" -lt 50 ]; then echo "efficient"; else echo "moderate"; fi) memory consumption
- **Peak Resource Usage:** Peak CPU ${PEAK_CPU}% and peak memory ${PEAK_MEM}% occurred during maximum load

---

## Detailed Resource Timeline

Resource monitoring was collected every second during the test. Key observations:

### CPU Usage Timeline
- **Average CPU Usage:** ${AVG_CPU}%
- **Peak CPU Usage:** ${PEAK_CPU}%
- **CPU Usage at Peak Load:** ${PEAK_STATE_CPU}%

### Memory Usage Timeline
- **Average Memory Usage:** ${AVG_MEM}%
- **Peak Memory Usage:** ${PEAK_MEM}%
- **Memory Usage at Peak Load:** ${PEAK_STATE_MEM}%

### Resource Usage Patterns

1. **Initial Phase (0-20%):** CPU ${RAMP1_CPU}%, Memory ${RAMP1_MEM}%
2. **Growth Phase (20-40%):** CPU ${RAMP2_CPU}%, Memory ${RAMP2_MEM}%
3. **Peak Phase (40-60%):** CPU ${PEAK_STATE_CPU}%, Memory ${PEAK_STATE_MEM}%
4. **Decline Phase (60-80%):** CPU ${RAMP3_CPU}%, Memory ${RAMP3_MEM}%

---

## Test Environment

- **OS:** $(uname -s)
- **Docker Version:** $(docker --version 2>/dev/null || echo "N/A")
- **Test Tool:** K6
- **Database:** PostgreSQL 15
- **Monitoring:** Docker Stats API
- **Container:** $container

---

## Recommendations

Based on the test results:

1. **Performance:** 
   $(if [ "$AVG_RESP" != "N/A" ] && [ "$(echo "$AVG_RESP" | sed 's/ms//' | cut -d'.' -f1)" -lt 500 ]; then 
       echo "Response times are within acceptable range."
   else 
       echo "Consider optimizing response times for better performance."
   fi)

2. **Resource Efficiency:** 
   $(if [ "$(echo "$AVG_CPU" | cut -d'.' -f1)" -lt 70 ]; then 
       echo "CPU usage is efficient. Application has headroom for additional load."
   else 
       echo "CPU usage is high. Consider optimizing or scaling horizontally."
   fi)

3. **Memory Usage:** 
   $(if [ "$(echo "$AVG_MEM" | cut -d'.' -f1)" -lt 70 ]; then 
       echo "Memory usage is within acceptable limits."
   else 
       echo "Memory usage is high. Monitor for potential memory leaks."
   fi)

---

## Notes

- All metrics were collected during the test execution
- Resource monitoring uses Docker's native stats API
- Response times are measured at the application level
- Memory limits may vary based on Docker configuration
- Test was run under isolated conditions

---

**Report Generated:** $(date '+%Y-%m-%d %H:%M:%S')  
**Report File:** $REPORT_FILE

EOF

    # Cleanup K6 output file after report generation
    rm -f "$K6_OUTPUT_FILE"
    
    # Verify report was created and has content
    if [ -f "$REPORT_FILE" ] && [ -s "$REPORT_FILE" ]; then
        REPORT_LINES=$(wc -l < "$REPORT_FILE" | tr -d ' ')
        echo "" >&2
        echo "==========================================" >&2
        echo "✓ Report Generated for $app_type Application!" >&2
        echo "==========================================" >&2
        echo "Report saved to: $REPORT_FILE" >&2
        echo "Report size: $REPORT_LINES lines" >&2
        echo "" >&2
        return 0
    else
        echo "" >&2
        echo "==========================================" >&2
        echo "✗ ERROR: Report generation failed!" >&2
        echo "==========================================" >&2
        echo "Report file not created or is empty: $REPORT_FILE" >&2
        echo "Check K6 debug file in reports/ directory for details" >&2
        echo "" >&2
        return 1
    fi
}

# Main execution
APP_TYPE=${1:-all}
SKIP_QUICK=${2:-false}

case "$APP_TYPE" in
    go)
        if ! generate_single_report "Go" "$GO_APP_CONTAINER" "$SKIP_QUICK"; then
            echo "ERROR: Failed to generate Go app report" >&2
            exit 1
        fi
        ;;
    ts)
        if ! generate_single_report "TypeScript" "$TS_APP_CONTAINER" "$SKIP_QUICK"; then
            echo "ERROR: Failed to generate TypeScript app report" >&2
            exit 1
        fi
        ;;
    elysia)
        if ! generate_single_report "TypeScript-Elysia" "$TS_ELYSIA_APP_CONTAINER" "$SKIP_QUICK"; then
            echo "ERROR: Failed to generate TypeScript-Elysia app report" >&2
            exit 1
        fi
        ;;
    both)
        echo "Generating separate reports for Go and TypeScript (Express) applications..." >&2
        echo "This will take approximately 10-12 minutes (includes quick validation tests)..." >&2
        echo "Note: Database will be cleared before each test to ensure fair comparison" >&2
        if ! generate_single_report "Go" "$GO_APP_CONTAINER" "$SKIP_QUICK"; then
            echo "ERROR: Failed to generate Go app report" >&2
            exit 1
        fi
        echo "Waiting 30 seconds before next test..." >&2
        sleep 30
        # Database will be cleared again in generate_single_report
        if ! generate_single_report "TypeScript" "$TS_APP_CONTAINER" "$SKIP_QUICK"; then
            echo "ERROR: Failed to generate TypeScript app report" >&2
            exit 1
        fi
        echo "" >&2
        echo "==========================================" >&2
        echo "✓ All Reports Generated Successfully!" >&2
        echo "==========================================" >&2
        echo "Reports saved in: $REPORT_DIR" >&2
        ls -lh "$REPORT_DIR"/performance_report_*.md 2>/dev/null | tail -2 >&2 || true
        ;;
    all)
        echo "Generating separate reports for ALL THREE applications..." >&2
        echo "This will take approximately 15-18 minutes (includes quick validation tests)..." >&2
        echo "Note: Database will be cleared before each test to ensure fair comparison" >&2
        if ! generate_single_report "Go" "$GO_APP_CONTAINER" "$SKIP_QUICK"; then
            echo "ERROR: Failed to generate Go app report" >&2
            exit 1
        fi
        echo "Waiting 30 seconds before next test..." >&2
        sleep 30
        if ! generate_single_report "TypeScript" "$TS_APP_CONTAINER" "$SKIP_QUICK"; then
            echo "ERROR: Failed to generate TypeScript app report" >&2
            exit 1
        fi
        echo "Waiting 30 seconds before next test..." >&2
        sleep 30
        if ! generate_single_report "TypeScript-Elysia" "$TS_ELYSIA_APP_CONTAINER" "$SKIP_QUICK"; then
            echo "ERROR: Failed to generate TypeScript-Elysia app report" >&2
            exit 1
        fi
        echo "" >&2
        echo "==========================================" >&2
        echo "✓ All Three Reports Generated Successfully!" >&2
        echo "==========================================" >&2
        echo "Reports saved in: $REPORT_DIR" >&2
        ls -lh "$REPORT_DIR"/performance_report_*.md 2>/dev/null | tail -3 >&2 || true
        ;;
    quick)
        echo "Running QUICK TEST only (no full test)..." >&2
        verify_report_generation "Go" "$GO_APP_CONTAINER"
        ;;
    *)
        echo "Usage: $0 [go|ts|elysia|both|all|quick] [skip-quick]" >&2
        echo "" >&2
        echo "Options:" >&2
        echo "  go         - Generate report for Go application only" >&2
        echo "  ts         - Generate report for TypeScript/Express application only" >&2
        echo "  elysia     - Generate report for TypeScript/Elysia application only" >&2
        echo "  both       - Generate reports for Go and TypeScript/Express applications" >&2
        echo "  all        - Generate reports for ALL THREE applications (default)" >&2
        echo "  quick      - Run quick test only (validation, no full test)" >&2
        echo "" >&2
        echo "Flags:" >&2
        echo "  skip-quick - Skip quick test validation (run full test directly)" >&2
        echo "" >&2
        echo "Note: By default, a quick test (5 requests, ~30s) runs first to verify" >&2
        echo "      report generation works before running the full 5-minute test." >&2
        exit 1
        ;;
esac
