#!/bin/bash

# K6 Performance Test Runner
# Usage: ./run-test.sh [go|ts|both]

TEST_TYPE=${1:-both}
PROMETHEUS_URL=${PROMETHEUS_URL:-"http://prometheus:9090/api/v1/write"}

case $TEST_TYPE in
  go)
    echo "Running K6 test for Go app..."
    docker compose run --rm \
      --entrypoint k6 \
      -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
      k6 \
      run \
      --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
      /scripts/test-go-app.js
    ;;
  ts)
    echo "Running K6 test for TypeScript app..."
    docker compose run --rm \
      --entrypoint k6 \
      -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
      k6 \
      run \
      --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
      /scripts/test-ts-app.js
    ;;
  both)
    echo "Running K6 test for both apps (comparison)..."
    docker compose run --rm \
      --entrypoint k6 \
      -e K6_PROMETHEUS_RW_SERVER_URL="$PROMETHEUS_URL" \
      k6 \
      run \
      --out experimental-prometheus-rw=namespace=k6,serverUrl="$PROMETHEUS_URL" \
      /scripts/test-both-apps.js
    ;;
  *)
    echo "Usage: $0 [go|ts|both]"
    exit 1
    ;;
esac

echo ""
echo "Test completed! Check Grafana at http://localhost:3001 for results."
echo "Prometheus metrics available at http://localhost:9091"

