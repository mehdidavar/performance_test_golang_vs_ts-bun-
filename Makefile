.PHONY: build run generate-data docker-up docker-down docker-logs help generate-report comparison comparison-all

# Build the application
build:
	go build -o app cmd/app/main.go

# Run the application
run: build
	./app

# Generate dummy data
generate-data:
	go build -o generate_data main.go
	./generate_data -count 100

# Generate multiple test datasets (small, medium, large, xlarge, xxlarge)
generate-test-data:
	@./scripts/generate-test-data.sh

# Run performance test with specific dataset size
# Usage: make test-with-data SIZE=medium TYPE=both
test-with-data:
	@./scripts/run-test-with-data.sh $(or $(SIZE),medium) $(or $(TYPE),both)

# Start Docker services
docker-up:
	docker compose up -d

# Stop Docker services
docker-down:
	docker compose down

# View Docker logs
docker-logs:
	docker compose logs -f

# Restart Docker services
docker-restart:
	docker compose restart

# Run all: start docker, generate data, build and run app
all: docker-up generate-data build
	@echo "Services started. Run './app' to start the server."

# Generate comprehensive performance report
# Usage: make generate-report [APP=go|ts|elysia|both|all] [SKIP_QUICK=true]
#   APP=go        - Generate report for Go app only
#   APP=ts        - Generate report for TypeScript/Express app only
#   APP=elysia    - Generate report for TypeScript/Elysia app only
#   APP=both      - Generate reports for Go and TypeScript/Express apps
#   APP=all       - Generate reports for ALL THREE apps (default)
#   SKIP_QUICK=true - Skip quick validation test (run full test directly)
generate-report:
	@./scripts/generate-performance-report.sh $(or $(APP),all) $(or $(SKIP_QUICK),false)
	@echo ""
	@echo "Report(s) generated in reports/ directory"

# Quick test only (validation, no full test)
quick-test:
	@./scripts/generate-performance-report.sh quick
	@echo ""
	@echo "Quick test completed"

# Create comparison document from existing reports (Go vs TS/Express only)
comparison:
	@./scripts/create-comparison.sh
	@echo ""
	@echo "Comparison file generated in reports/ directory"

# Create comparison document from all three app reports
comparison-all:
	@./scripts/create-comparison-all.sh
	@echo ""
	@echo "Three-way comparison file generated in reports/ directory"

help:
	@echo "Available commands:"
	@echo "  make build          - Build the Go application"
	@echo "  make run            - Build and run the Go application"
	@echo "  make generate-data  - Generate dummy JSON data"
	@echo "  make docker-up      - Start Docker services (PostgreSQL, Prometheus, Grafana)"
	@echo "  make docker-down    - Stop Docker services"
	@echo "  make docker-logs    - View Docker logs"
	@echo "  make docker-restart - Restart Docker services"
	@echo "  make all            - Start docker, generate data, and build app"
	@echo ""
	@echo "Performance Testing:"
	@echo "  make generate-report [APP=go|ts|elysia|both|all] [SKIP_QUICK=true]"
	@echo "    Generate detailed performance report"
	@echo "    APP=go        - Go app only"
	@echo "    APP=ts        - TypeScript/Express app only"
	@echo "    APP=elysia    - TypeScript/Elysia app only"
	@echo "    APP=both      - Go and TypeScript/Express apps"
	@echo "    APP=all       - ALL THREE apps (default)"
	@echo "    SKIP_QUICK=true - Skip quick validation test"
	@echo ""
	@echo "  make quick-test     - Run quick validation test only (5 requests, ~30s)"
	@echo "  make comparison     - Create comparison (Go vs TS/Express)"
	@echo "  make comparison-all - Create three-way comparison (all apps)"

