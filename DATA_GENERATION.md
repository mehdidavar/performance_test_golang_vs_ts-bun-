# Data Generation Guide

This guide explains how to generate multiple JSON datasets with different sizes for performance testing.

## Quick Start

### Generate Single Dataset

```bash
# Generate 100 records per entity (default)
./generate_data -count 100

# Generate 1000 records per entity
./generate_data -count 1000

# Generate with custom suffix
./generate_data -count 500 -suffix "_custom"
```

### Generate Multiple Datasets (Recommended)

Generate all test datasets at once:

```bash
# Using the script (recommended)
./scripts/generate-test-data.sh

# Or directly
./generate_data -multi
```

This generates 5 datasets:
- **Small**: 100 records per entity (suffix: `_small`)
- **Medium**: 500 records per entity (suffix: `_medium`)
- **Large**: 1,000 records per entity (suffix: `_large`)
- **XLarge**: 5,000 records per entity (suffix: `_xlarge`)
- **XXLarge**: 10,000 records per entity (suffix: `_xxlarge`)

## Generated Files

After running `./generate_data -multi`, you'll have:

```
data/
├── vehicles_small.json      (100 vehicles)
├── sellers_small.json       (100 sellers)
├── leads_small.json         (100 leads)
├── deals_small.json         (100 deals)
├── vehicles_medium.json    (500 vehicles)
├── sellers_medium.json     (500 sellers)
├── leads_medium.json        (500 leads)
├── deals_medium.json        (500 deals)
├── vehicles_large.json      (1,000 vehicles)
├── sellers_large.json       (1,000 sellers)
├── leads_large.json         (1,000 leads)
├── deals_large.json         (1,000 deals)
├── vehicles_xlarge.json     (5,000 vehicles)
├── sellers_xlarge.json      (5,000 sellers)
├── leads_xlarge.json        (5,000 leads)
├── deals_xlarge.json        (5,000 deals)
├── vehicles_xxlarge.json    (10,000 vehicles)
├── sellers_xxlarge.json     (10,000 sellers)
├── leads_xxlarge.json       (10,000 leads)
└── deals_xxlarge.json       (10,000 deals)
```

## Command Line Options

### Basic Usage

```bash
./generate_data [flags]
```

### Flags

- `-count <number>`: Number of records to generate for each entity (default: 100)
- `-output <directory>`: Output directory for JSON files (default: "data")
- `-suffix <string>`: Suffix to append to filenames (e.g., "_small", "_large")
- `-multi`: Generate multiple datasets with different sizes

### Examples

```bash
# Generate single dataset with 500 records
./generate_data -count 500

# Generate with custom suffix
./generate_data -count 1000 -suffix "_test"

# Generate to custom directory
./generate_data -count 200 -output "test_data"

# Generate multiple datasets
./generate_data -multi

# Generate multiple datasets to custom directory
./generate_data -multi -output "test_data"
```

## Using Datasets for Performance Testing

### Method 1: Using the Test Script

```bash
# Test with medium dataset (500 records)
./scripts/run-test-with-data.sh medium both

# Test with large dataset (1000 records)
./scripts/run-test-with-data.sh large both

# Test with xlarge dataset (5000 records)
./scripts/run-test-with-data.sh xlarge go
```

### Method 2: Manual Selection

```bash
# Copy desired dataset to default filenames
cp data/vehicles_large.json data/vehicles.json
cp data/sellers_large.json data/sellers.json
cp data/leads_large.json data/leads.json
cp data/deals_large.json data/deals.json

# Run your application
./app

# Or trigger import
curl -X POST http://localhost:8080/run
```

### Method 3: Using Make

```bash
# Generate all test datasets
make generate-test-data

# Run test with specific dataset size
make test-with-data SIZE=large TYPE=both
```

## Performance Testing Workflow

### 1. Generate All Datasets

```bash
./scripts/generate-test-data.sh
```

### 2. Test with Small Dataset (Baseline)

```bash
./scripts/run-test-with-data.sh small both
# Check Grafana for results
```

### 3. Test with Medium Dataset

```bash
./scripts/run-test-with-data.sh medium both
# Compare results with small dataset
```

### 4. Test with Large Dataset

```bash
./scripts/run-test-with-data.sh large both
# Analyze performance degradation
```

### 5. Test with XLarge Dataset (Stress Test)

```bash
./scripts/run-test-with-data.sh xlarge both
# Test system limits
```

### 6. Test with XXLarge Dataset (Extreme Test)

```bash
./scripts/run-test-with-data.sh xxlarge both
# Maximum load test
```

## Dataset Sizes Reference

| Size    | Records/Entity | Total Records | Estimated Size | Use Case |
|---------|----------------|---------------|----------------|----------|
| Small   | 100            | 400           | ~500 KB        | Quick tests, development |
| Medium  | 500            | 2,000         | ~2.5 MB        | Standard testing |
| Large   | 1,000          | 4,000         | ~5 MB          | Performance testing |
| XLarge  | 5,000          | 20,000        | ~25 MB         | Stress testing |
| XXLarge | 10,000         | 40,000        | ~50 MB         | Extreme load testing |

## Custom Dataset Sizes

To create custom dataset sizes, edit `main.go` and modify the `generateMultipleDatasets` function:

```go
datasets := []struct {
    name  string
    count int
    suffix string
}{
    {"Custom", 2500, "_custom"},
    // Add more as needed
}
```

Then rebuild:
```bash
go build -o generate_data main.go
./generate_data -multi
```

## Tips

1. **Start Small**: Always test with small datasets first to verify everything works
2. **Monitor Resources**: Large datasets can consume significant memory and CPU
3. **Database Cleanup**: Clear database between tests for accurate comparisons:
   ```bash
   docker compose exec postgres psql -U test_perf_user -d test_performance -c "TRUNCATE vehicles, sellers, leads, deals CASCADE;"
   ```
4. **Disk Space**: XXLarge datasets can be ~50MB, ensure sufficient disk space
5. **Generation Time**: Large datasets take longer to generate (XXLarge can take 1-2 minutes)

## Troubleshooting

### Out of Memory
- Reduce dataset size
- Generate datasets one at a time instead of using `-multi`

### Slow Generation
- This is normal for large datasets
- Consider generating only needed sizes

### Files Not Found
- Ensure you've run `./generate_data -multi` first
- Check that files exist in the `data/` directory

