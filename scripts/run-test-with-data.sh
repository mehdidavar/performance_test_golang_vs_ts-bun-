#!/bin/bash

# Run performance test with a specific dataset size
# Usage: ./scripts/run-test-with-data.sh [small|medium|large|xlarge|xxlarge] [go|ts|both]

DATASET_SIZE=${1:-"medium"}
TEST_TYPE=${2:-"both"}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$PROJECT_ROOT" || exit 1

# Map dataset size to suffix
case $DATASET_SIZE in
  small)
    SUFFIX="_small"
    ;;
  medium)
    SUFFIX="_medium"
    ;;
  large)
    SUFFIX="_large"
    ;;
  xlarge)
    SUFFIX="_xlarge"
    ;;
  xxlarge)
    SUFFIX="_xxlarge"
    ;;
  *)
    echo "Error: Invalid dataset size. Use: small, medium, large, xlarge, or xxlarge"
    exit 1
    ;;
esac

# Check if dataset exists
if [ ! -f "data/vehicles${SUFFIX}.json" ]; then
    echo "Dataset with suffix ${SUFFIX} not found!"
    echo "Generating it now..."
    ./scripts/generate-test-data.sh
fi

# Copy the selected dataset to the default filenames
echo "Preparing dataset: ${DATASET_SIZE} (${SUFFIX})"
cp "data/vehicles${SUFFIX}.json" "data/vehicles.json"
cp "data/sellers${SUFFIX}.json" "data/sellers.json"
cp "data/leads${SUFFIX}.json" "data/leads.json"
cp "data/deals${SUFFIX}.json" "data/deals.json"

echo "Dataset prepared. Running performance test..."

# Run the performance test
if [ -f "k6/run-test.sh" ]; then
    ./k6/run-test.sh "$TEST_TYPE"
else
    echo "Error: k6/run-test.sh not found"
    exit 1
fi

