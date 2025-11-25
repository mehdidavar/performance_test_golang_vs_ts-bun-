# TypeScript Elysia Performance Test App

This is a TypeScript application using the Elysia framework and Bun runtime for performance testing.

## Features

- **Elysia Framework**: Modern, fast web framework built for Bun
- **Bun Runtime**: Lightning-fast JavaScript runtime
- **PostgreSQL**: Database for storing test data
- **Prometheus Metrics**: Built-in metrics collection
- **Worker Pool**: Concurrent data processing
- **Data Normalization**: Automatic data validation and normalization

## Endpoints

- `GET /health` - Health check endpoint
- `GET /stats` - Get database statistics
- `POST /run` - Start data import process
- `GET /metrics` - Prometheus metrics endpoint

## Development

```bash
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

## Environment Variables

- `DB_HOST` - Database host (default: localhost)
- `DB_PORT` - Database port (default: 5433)
- `DB_USER` - Database user (default: test_perf_user)
- `DB_PASSWORD` - Database password (default: test_perf_pass)
- `DB_NAME` - Database name (default: test_performance)
- `PORT` - Server port (default: 8080)
- `WORKERS` - Number of worker threads (default: 10)
- `DATA_PATH` - Path to JSON data files (default: data)

## Performance

Elysia is designed for high performance:
- Zero-cost abstractions
- Native TypeScript support
- Built specifically for Bun
- Optimized routing and parsing
- Minimal overhead

## Comparison with Express

This app uses Elysia instead of Express for better performance:
- Faster request handling
- Lower memory usage
- Better TypeScript integration
- Modern async/await patterns

