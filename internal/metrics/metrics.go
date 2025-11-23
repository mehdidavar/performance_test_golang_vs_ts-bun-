package metrics

import (
	"github.com/prometheus/client_golang/prometheus"
	"github.com/prometheus/client_golang/prometheus/promauto"
)

var (
	// HTTP metrics
	HttpRequestsTotal = promauto.NewCounterVec(
		prometheus.CounterOpts{
			Name: "http_requests_total",
			Help: "Total number of HTTP requests",
		},
		[]string{"method", "endpoint", "status"},
	)

	HttpRequestDuration = promauto.NewHistogramVec(
		prometheus.HistogramOpts{
			Name:    "http_request_duration_seconds",
			Help:    "HTTP request duration in seconds",
			Buckets: prometheus.DefBuckets,
		},
		[]string{"method", "endpoint"},
	)

	// Database metrics
	DatabaseOperationsTotal = promauto.NewCounterVec(
		prometheus.CounterOpts{
			Name: "database_operations_total",
			Help: "Total number of database operations",
		},
		[]string{"operation", "table", "status"},
	)

	DatabaseOperationDuration = promauto.NewHistogramVec(
		prometheus.HistogramOpts{
			Name:    "database_operation_duration_seconds",
			Help:    "Database operation duration in seconds",
			Buckets: prometheus.DefBuckets,
		},
		[]string{"operation", "table"},
	)

	// Worker pool metrics
	WorkerPoolJobsTotal = promauto.NewCounterVec(
		prometheus.CounterOpts{
			Name: "worker_pool_jobs_total",
			Help: "Total number of jobs processed",
		},
		[]string{"job_type", "status"},
	)

	WorkerPoolJobsInQueue = promauto.NewGaugeVec(
		prometheus.GaugeOpts{
			Name: "worker_pool_jobs_in_queue",
			Help: "Number of jobs currently in queue",
		},
		[]string{"job_type"},
	)

	// Import metrics
	ImportDuration = promauto.NewHistogram(
		prometheus.HistogramOpts{
			Name:    "import_duration_seconds",
			Help:    "Data import duration in seconds",
			Buckets: []float64{1, 5, 10, 30, 60, 120, 300, 600},
		},
	)

	ImportRecordsTotal = promauto.NewCounterVec(
		prometheus.CounterOpts{
			Name: "import_records_total",
			Help: "Total number of records imported",
		},
		[]string{"entity_type"},
	)

	ImportErrorsTotal = promauto.NewCounter(
		prometheus.CounterOpts{
			Name: "import_errors_total",
			Help: "Total number of import errors",
		},
	)
)

