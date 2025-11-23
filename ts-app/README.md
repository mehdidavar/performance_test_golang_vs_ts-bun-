# TypeScript/Bun/Express Application

This is the TypeScript version of the test performance application, built with Bun, Express, and TypeScript.

## Features

- **Runtime**: Bun (fast JavaScript runtime)
- **Framework**: Express.js
- **Language**: TypeScript
- **Database**: PostgreSQL with connection pooling
- **Concurrency**: Worker pool pattern for efficient processing

## Project Structure

```
ts-app/
├── src/
│   ├── controllers/    # Request handlers
│   ├── db/            # Database connection and queries
│   ├── models/        # TypeScript interfaces
│   ├── normalizer/    # Data normalization logic
│   ├── validator/     # Validation functions
│   ├── worker/        # Worker pool implementation
│   └── index.ts        # Main application entry point
├── Dockerfile
├── package.json
└── tsconfig.json
```

## API Endpoints

Same as the Go application:

- `POST /run` - Import and normalize JSON data
- `GET /stats` - Get database statistics
- `GET /health` - Health check

## Development

```bash
# Install dependencies
bun install

# Run in development mode
bun run dev

# Build
bun run build

# Type check
bun run typecheck
```

## Docker

The application is included in the main `docker-compose.yml` as the `ts-app` service:

```bash
# Build and start
docker compose up -d --build ts-app

# View logs
docker compose logs -f ts-app
```

## Environment Variables

- `DB_HOST` - Database host (default: localhost)
- `DB_PORT` - Database port (default: 5433)
- `DB_USER` - Database user
- `DB_PASSWORD` - Database password
- `DB_NAME` - Database name
- `PORT` - Application port (default: 8080)
- `WORKERS` - Number of worker threads (default: 10)
- `DATA_PATH` - Path to JSON data files (default: data)

## Port

The TypeScript app runs on port **8081** by default (configurable via `TS_APP_PORT` environment variable) to avoid conflicts with the Go app on port 8080.

