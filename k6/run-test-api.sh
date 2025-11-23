#!/bin/bash

# API-based K6 Test Runner
# This script triggers K6 tests via a simple HTTP endpoint

TEST_TYPE=${1:-both}
API_URL=${2:-"http://localhost:8082"}

echo "Triggering K6 test: $TEST_TYPE"
echo "API URL: $API_URL"

curl -X POST "${API_URL}/run-test" \
  -H "Content-Type: application/json" \
  -d "{\"test_type\": \"${TEST_TYPE}\"}"

echo ""
echo "Test triggered! Check logs: docker compose logs -f k6-runner"

