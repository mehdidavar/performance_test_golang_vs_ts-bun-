# TypeScript Elysia App Setup

This document describes the newly added TypeScript application using the Elysia framework.

## Overview

The Elysia app is a modern, high-performance web framework built specifically for Bun runtime. It provides the same functionality as the Go and Express apps but with better performance characteristics than traditional Node.js frameworks.

## Key Features

- **Elysia Framework**: Modern web framework optimized for Bun
- **Bun Runtime**: Fast JavaScript runtime with native TypeScript support
- **Zero-Cost Abstractions**: Minimal overhead compared to Express
- **Type Safety**: Full TypeScript support with better type inference
- **Same API**: Identical endpoints to Go and Express apps for fair comparison

## Architecture

```
ts-elysia-app/
├── src/
│   ├── index.ts              # Main application entry point with Elysia
│   ├── controllers/
│   │   └── importController.ts
│   ├── db/
│   │   ├── db.ts             # Database connection pool
│   │   └── queries.ts        # SQL queries
│   ├── metrics/
│   │   └── metrics.ts        # Prometheus metrics
│   ├── models/
│   │   └── models.ts         # TypeScript interfaces
│   ├── normalizer/
│   │   └── normalizer.ts     # Data normalization logic
│   ├── validator/
│   │   └── validator.ts      # Input validation
│   └── worker/
│       └── worker.ts         # Worker pool implementation
├── Dockerfile                # Multi-stage Docker build
├── package.json              # Dependencies and scripts
├── tsconfig.json             # TypeScript configuration
└── README.md                 # App-specific documentation
```

## Running the App

### Using Docker Compose (Recommended)

```bash
# Start all services including the Elysia app
docker compose up -d

# View logs for the Elysia app
docker compose logs -f ts-elysia-app

# Restart just the Elysia app
docker compose restart ts-elysia-app

# Rebuild and restart the Elysia app
docker compose up -d --build ts-elysia-app
```

### Local Development (Requires Bun)

```bash
cd ts-elysia-app

# Install dependencies
bun install

# Run in development mode
bun run dev

# Type check
bun run typecheck

# Build
bun run build

# Run production build
bun run start
```

## API Endpoints

All endpoints are identical to the Go and Express apps:

### Health Check
```bash
curl http://localhost:8083/health
```

### Get Statistics
```bash
curl http://localhost:8083/stats
```

### Import Data
```bash
curl -X POST http://localhost:8083/run
```

### Prometheus Metrics
```bash
curl http://localhost:8083/metrics
```

## Configuration

Environment variables (set in docker-compose.yml):

```env
DB_HOST=postgres
DB_PORT=5432
DB_USER=test_perf_user
DB_PASSWORD=test_perf_pass
DB_NAME=test_performance
PORT=8083
WORKERS=10
DATA_PATH=/app/data
```

## Performance Testing

### Test Only Elysia App
```bash
docker compose exec k6 k6 run /scripts/test-ts-elysia-app.js
```

### Test All Apps (Comparison)
```bash
docker compose exec k6 k6 run /scripts/test-all-apps.js
```

## Performance Characteristics

### Advantages over Express
- **Faster Request Handling**: ~2-3x faster than Express on Bun
- **Lower Memory Usage**: More efficient memory allocation
- **Better Type Safety**: Native TypeScript support without middleware
- **Modern API**: Clean async/await patterns throughout

### Compared to Go
- **Similar Performance**: Elysia on Bun approaches Go's performance
- **Developer Experience**: TypeScript provides better IDE support
- **Ecosystem**: Access to npm packages and JavaScript ecosystem

## Monitoring

The Elysia app is automatically monitored by Prometheus:

- **Job Name**: `ts-elysia-app`
- **Metrics Endpoint**: `http://ts-elysia-app:8080/metrics`
- **Scrape Interval**: 10 seconds

View metrics in:
- **Prometheus**: http://localhost:9091
- **Grafana**: http://localhost:3001

## Differences from Express App

### Framework API
```typescript
// Express
app.get('/health', (req, res) => {
  res.json({ status: 'healthy' });
});

// Elysia
app.get('/health', () => {
  return { status: 'healthy' };
});
```

### Middleware
```typescript
// Express - Using traditional middleware
app.use((req, res, next) => {
  // middleware logic
  next();
});

// Elysia - Using lifecycle hooks
app.onBeforeHandle(({ request, set }) => {
  // before handle logic
});
```

### Response Handling
```typescript
// Express - Imperative
res.status(500).json({ error: 'message' });

// Elysia - Declarative
set.status = 500;
return { error: 'message' };
```

## Troubleshooting

### Container Won't Start
```bash
# Check logs
docker compose logs ts-elysia-app

# Rebuild from scratch
docker compose build --no-cache ts-elysia-app
docker compose up -d ts-elysia-app
```

### Connection Issues
```bash
# Check if container is running
docker compose ps

# Verify network connectivity
docker compose exec ts-elysia-app curl http://postgres:5432

# Check environment variables
docker compose exec ts-elysia-app env
```

### Performance Issues
```bash
# Check resource usage
docker stats test_performance_ts_elysia_app

# Increase worker count
# Edit docker-compose.yml and set WORKERS=20
docker compose up -d ts-elysia-app
```

## Benchmarking Tips

For accurate performance comparisons:

1. **Use the same dataset**: Generate data once and use for all tests
2. **Run tests sequentially**: Don't run multiple apps simultaneously
3. **Clear database**: Reset between tests for consistent results
4. **Monitor resources**: Use `docker stats` during tests
5. **Multiple runs**: Average results from 3-5 test runs

## Next Steps

1. Start all services: `docker compose up -d`
2. Check Elysia app health: `curl http://localhost:8083/health`
3. Run performance tests: See k6 scripts in `k6/scripts/`
4. View results in Grafana: http://localhost:3001
5. Compare with other apps using the test-all-apps.js script

## Resources

- [Elysia Documentation](https://elysiajs.com/)
- [Bun Documentation](https://bun.sh/docs)
- [TypeScript Documentation](https://www.typescriptlang.org/)

