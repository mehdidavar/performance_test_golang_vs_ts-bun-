import { Registry, Counter, Histogram, Gauge } from "prom-client";

export const register = new Registry();

// HTTP metrics
export const httpRequestsTotal = new Counter({
  name: "http_requests_total",
  help: "Total number of HTTP requests",
  labelNames: ["method", "endpoint", "status"],
  registers: [register],
});

export const httpRequestDuration = new Histogram({
  name: "http_request_duration_seconds",
  help: "HTTP request duration in seconds",
  labelNames: ["method", "endpoint"],
  buckets: [0.001, 0.005, 0.01, 0.05, 0.1, 0.5, 1, 5, 10],
  registers: [register],
});

// Database metrics
export const databaseOperationsTotal = new Counter({
  name: "database_operations_total",
  help: "Total number of database operations",
  labelNames: ["operation", "table", "status"],
  registers: [register],
});

export const databaseOperationDuration = new Histogram({
  name: "database_operation_duration_seconds",
  help: "Database operation duration in seconds",
  labelNames: ["operation", "table"],
  buckets: [0.001, 0.005, 0.01, 0.05, 0.1, 0.5, 1, 5],
  registers: [register],
});

// Worker pool metrics
export const workerPoolJobsTotal = new Counter({
  name: "worker_pool_jobs_total",
  help: "Total number of jobs processed",
  labelNames: ["job_type", "status"],
  registers: [register],
});

export const workerPoolJobsInQueue = new Gauge({
  name: "worker_pool_jobs_in_queue",
  help: "Number of jobs currently in queue",
  labelNames: ["job_type"],
  registers: [register],
});

// Import metrics
export const importDuration = new Histogram({
  name: "import_duration_seconds",
  help: "Data import duration in seconds",
  buckets: [1, 5, 10, 30, 60, 120, 300, 600],
  registers: [register],
});

export const importRecordsTotal = new Counter({
  name: "import_records_total",
  help: "Total number of records imported",
  labelNames: ["entity_type"],
  registers: [register],
});

export const importErrorsTotal = new Counter({
  name: "import_errors_total",
  help: "Total number of import errors",
  registers: [register],
});

