.PHONY: build run generate-data docker-up docker-down docker-logs help generate-report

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
# Usage: make generate-report [APP=go|ts|both] [SKIP_QUICK=true]
#   APP=go        - Generate report for Go app only
#   APP=ts        - Generate report for TypeScript app only
#   APP=both      - Generate separate reports for both apps (default)
#   SKIP_QUICK=true - Skip quick validation test (run full test directly)
generate-report:
	@./scripts/generate-performance-report.sh $(or $(APP),both) $(or $(SKIP_QUICK),false)
	@echo ""
	@echo "Report(s) generated in reports/ directory"

# Quick test only (validation, no full test)
quick-test:
	@./scripts/generate-performance-report.sh quick
	@echo ""
	@echo "Quick test completed"

# Create comparison document from existing reports
comparison:
	@./scripts/create-comparison.sh
	@echo ""
	@echo "Comparison file generated in reports/ directory"

help:
	@echo "Available commands:"
	@echo "  make build          - Build the application"
	@echo "  make run            - Build and run the application"
	@echo "  make generate-data  - Generate dummy JSON data"
	@echo "  make docker-up      - Start Docker services (PostgreSQL, Prometheus, Grafana)"
	@echo "  make docker-down    - Stop Docker services"
	@echo "  make docker-logs    - View Docker logs"
	@echo "  make docker-restart - Restart Docker services"
	@echo "  make all            - Start docker, generate data, and build app"
	@echo "  make generate-report [APP=go|ts|both] [SKIP_QUICK=true] - Generate detailed performance report"
	@echo "    APP=go        - Go app only"
	@echo "    APP=ts        - TypeScript app only"
	@echo "    APP=both      - Both apps separately (default)"
	@echo "    SKIP_QUICK=true - Skip quick validation test"
	@echo "  make quick-test - Run quick validation test only (5 requests, ~30s)"
	@echo "  make comparison - Create comparison document from existing reports"

