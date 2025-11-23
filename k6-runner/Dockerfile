# Build stage
FROM golang:1.23-alpine AS builder

WORKDIR /app

# Copy go mod files
COPY go.mod go.sum ./
RUN go mod download

# Copy source code
COPY k6-runner/ ./k6-runner/

# Build the application
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o /app/k6-runner-bin ./k6-runner

# Final stage
FROM alpine:latest

# Install docker-cli for docker compose commands
RUN apk --no-cache add ca-certificates docker-cli docker-compose

WORKDIR /app

# Copy the binary from builder
COPY --from=builder /app/k6-runner-bin ./k6-runner

# Expose port
EXPOSE 8082

# Run the application
CMD ["./k6-runner"]

