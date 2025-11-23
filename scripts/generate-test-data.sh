#!/bin/bash

# Generate multiple test datasets with different sizes
# Usage: ./scripts/generate-test-data.sh [output_dir]

OUTPUT_DIR=${1:-"data"}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$PROJECT_ROOT" || exit 1

# Build the generator if needed
if [ ! -f "./generate_data" ]; then
    echo "Building generate_data binary..."
    go build -o generate_data main.go
fi

echo "Generating multiple test datasets..."
echo "Output directory: $OUTPUT_DIR"
echo ""

# Generate multiple datasets
./generate_data -multi -output "$OUTPUT_DIR"

echo ""
echo "✓ All test datasets generated successfully!"
echo ""
echo "Available datasets:"
echo "  - Small:   100 records per entity   (suffix: _small)"
echo "  - Medium:  500 records per entity   (suffix: _medium)"
echo "  - Large:   1000 records per entity  (suffix: _large)"
echo "  - XLarge:  5000 records per entity  (suffix: _xlarge)"
echo "  - XXLarge: 10000 records per entity (suffix: _xxlarge)"
echo ""
echo "Files are in: $OUTPUT_DIR/"

