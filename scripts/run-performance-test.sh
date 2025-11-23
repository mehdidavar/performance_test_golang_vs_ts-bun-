#!/bin/bash

# Performance Test Runner Script
# This script runs K6 performance tests via the API

set -e

API_URL="${K6_RUNNER_URL:-http://localhost:8082}"
TEST_TYPE="${1:-both}"

echo "🚀 Starting K6 performance test..."
echo "Test Type: $TEST_TYPE"
echo "API URL: $API_URL"
echo ""

# Check if API is available
if ! curl -s -f "$API_URL/health" > /dev/null; then
    echo "❌ Error: K6 Runner API is not available at $API_URL"
    echo "   Make sure docker compose is running: docker compose up -d"
    exit 1
fi

# Run the test
echo "📊 Triggering test..."
RESPONSE=$(curl -s -X POST "$API_URL/run-test" \
    -H "Content-Type: application/json" \
    -d "{\"test_type\": \"$TEST_TYPE\"}")

echo "$RESPONSE" | jq '.' 2>/dev/null || echo "$RESPONSE"
echo ""

# Check if test started successfully
if echo "$RESPONSE" | grep -q '"success":true'; then
    echo "✅ Test started successfully!"
    echo ""
    echo "📈 Monitor results in Grafana:"
    echo "   http://localhost:3001"
    echo ""
    echo "⏱️  Test will run for approximately 5-6 minutes"
    echo "   Check logs: docker compose logs -f k6-runner"
else
    echo "❌ Failed to start test"
    exit 1
fi

