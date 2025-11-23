# Test Performance Project

This project generates dummy data for vehicles, leads, sellers, and deals, and provides infrastructure for database storage and monitoring.

## Project Structure

- `main.go` - Go binary to generate dummy JSON data
- `docker-compose.yml` - Docker Compose configuration for PostgreSQL, Prometheus, and Grafana
- `data/` - Directory where generated JSON files are stored
- `docker/` - Docker configuration files

## Prerequisites

- Go 1.21 or higher
- Docker and Docker Compose

## Quick Start

### macOS

**Quick setup on macOS (Docker Desktop required):**
```bash
./QUICK_START_MAC.sh
```

This script will:
- Check Docker installation
- Build and start all services
- Display access URLs and next steps

### VPS Deployment

**For deploying on a VPS, see the comprehensive guide:**
- **[VPS_DEPLOYMENT.md](VPS_DEPLOYMENT.md)** - Complete step-by-step VPS deployment instructions

**Quick start on VPS:**
```bash
# Upload project to VPS, then run:
sudo bash QUICK_START_VPS.sh
```

## Environment Variables

Create a `.env` file in the root directory with the following variables (or use defaults):

```env
# PostgreSQL Configuration
POSTGRES_USER=test_perf_user
POSTGRES_PASSWORD=test_perf_pass
POSTGRES_DB=test_performance
POSTGRES_PORT=5433

# Prometheus Configuration
PROMETHEUS_PORT=9091

# Grafana Configuration
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=admin
GRAFANA_PORT=3001
```

**Note:** The ports are set to non-standard values (5433, 9091, 3001) to avoid conflicts with other applications on your VPS.

## Usage

### 1. Start Docker Services

Start PostgreSQL, Prometheus, and Grafana:

```bash
docker compose up -d
```

This will:
- Start PostgreSQL on port 5433 (default) with initialized tables
- Start Prometheus on port 9091 (default)
- Start Grafana on port 3001 (default)

### 2. Generate Dummy Data

**Single Dataset:**
```bash
./generate_data -count 100
```

**Multiple Datasets (Recommended for Performance Testing):**
```bash
# Generate 5 datasets with different sizes (small, medium, large, xlarge, xxlarge)
./generate_data -multi

# Or use the helper script
./scripts/generate-test-data.sh
```

The `-count` flag specifies how many records to generate for each entity (vehicles, sellers, leads, deals).

**Generated files:**
- Single dataset: `data/vehicles.json`, `data/sellers.json`, `data/leads.json`, `data/deals.json`
- Multiple datasets: Files with suffixes `_small`, `_medium`, `_large`, `_xlarge`, `_xxlarge`

See [DATA_GENERATION.md](DATA_GENERATION.md) for detailed information about dataset generation.

### 3. Access Services

- **PostgreSQL**: `localhost:5433`
  - User: `test_perf_user` (or from .env)
  - Password: `test_perf_pass` (or from .env)
  - Database: `test_performance`

- **Prometheus**: http://localhost:9091

- **Grafana**: http://localhost:3001
  - Default username: `admin`
  - Default password: `admin`
  - Prometheus and PostgreSQL datasources are pre-configured

## Database Schema

The PostgreSQL database includes the following tables:

- **vehicles**: id, vin, make, model, year, color, price, mileage, is_complete
- **sellers**: id, name, email, phone, address, company, is_complete
- **leads**: id, seller_id, vehicle_id, name, email, phone, status, source, is_complete
- **deals**: id, vehicle_id, seller_id, amount, status, date, notes, is_complete

All tables include `created_at` and `updated_at` timestamps with automatic triggers.

## Docker Commands

```bash
# Start services
docker compose up -d

# Stop services
docker compose down

# View logs
docker compose logs -f

# Restart services
docker compose restart

# Remove volumes (WARNING: deletes data)
docker compose down -v
```

## Application

The main application is located in `cmd/app/` and provides a REST API to import and normalize JSON data.

### Build and Run

```bash
# Build the application
go build -o app cmd/app/main.go

# Or use Make
make build

# Run the application
./app

# Or use Make
make run
```

### Environment Variables

The application uses the following environment variables (with defaults):

```env
# Database Configuration
DB_HOST=localhost
DB_PORT=5433
DB_USER=test_perf_user
DB_PASSWORD=test_perf_pass
DB_NAME=test_performance

# Or use DATABASE_URL
DATABASE_URL=postgres://user:pass@localhost:5433/test_performance?sslmode=disable

# Server Configuration
PORT=8080
GIN_MODE=release

# Worker Configuration
WORKERS=10
```

### API Endpoints

#### POST /run
Imports and normalizes JSON data from the `data/` directory into PostgreSQL.

**Request:**
```bash
curl -X POST http://localhost:8080/run
```

**Response:**
```json
{
  "success": true,
  "duration": "2.5s",
  "stats": {
    "vehicles": 100,
    "sellers": 100,
    "leads": 100,
    "deals": 100
  },
  "errors": 0
}
```

#### GET /stats
Get current database statistics.

**Request:**
```bash
curl http://localhost:8080/stats
```

**Response:**
```json
{
  "stats": {
    "vehicles": 100,
    "sellers": 100,
    "leads": 100,
    "deals": 100
  }
}
```

#### GET /health
Health check endpoint.

**Request:**
```bash
curl http://localhost:8080/health
```

### Data Normalization Rules

The application normalizes data according to the following rules:

#### Leads
- **Email**: Must be valid, otherwise set to `null`
- **Phone**: Must be valid, otherwise set to `null`
- **Status**: If invalid, randomly assigned from valid statuses
- **Source**: If invalid, randomly assigned from valid sources
- **Seller/Vehicle**: If neither exists, randomly assigns a vehicle

#### Vehicles
- **ID**: Must be valid UUID, otherwise generates new UUID
- **Fields**: Invalid fields (empty/null) are set to "unknown"
- **Year**: Invalid years default to 2020

#### Deals
- **ID**: Must be valid UUID, otherwise generates new UUID
- **Status**: If invalid, randomly assigned from valid statuses
- **Vehicle/Seller**: Every deal must have both; if missing/invalid, randomly assigned

### Architecture

- **Web Framework**: Gin (lightweight and fast)
- **Database**: PostgreSQL with connection pooling
- **Concurrency**: Worker pool pattern for efficient processing
- **Validation**: Custom validators for email, phone, UUID, status
- **Normalization**: Separate normalizer package for data cleaning

### Performance

- Optimized for VPS resources with configurable worker pool
- Connection pooling (5-25 connections)
- Concurrent processing of all entities
- Efficient batch operations

