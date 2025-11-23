package main

import (
	"context"
	"fmt"
	"log"
	"os"
	"os/signal"
	"syscall"
	"time"

	"test_performance/internal/db"
	"test_performance/internal/metrics"
	"test_performance/internal/models"
	"test_performance/internal/normalizer"
	"test_performance/internal/worker"

	"github.com/gin-gonic/gin"
	"github.com/prometheus/client_golang/prometheus"
	"github.com/prometheus/client_golang/prometheus/promhttp"
)

func main() {
	// Initialize database
	if err := db.InitDB(); err != nil {
		log.Fatalf("Failed to initialize database: %v", err)
	}
	defer db.CloseDB()

	// Set Gin mode
	if os.Getenv("GIN_MODE") == "" {
		gin.SetMode(gin.ReleaseMode)
	}

	// Create router
	r := gin.Default()

	// Health check endpoint
	r.GET("/health", func(c *gin.Context) {
		start := time.Now()
		ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()

		status := "healthy"
		statusCode := 200
		if err := db.Pool.Ping(ctx); err != nil {
			status = "unhealthy"
			statusCode = 500
			metrics.HttpRequestsTotal.WithLabelValues("GET", "/health", "500").Inc()
			c.JSON(statusCode, gin.H{"status": status, "error": err.Error()})
		} else {
			metrics.HttpRequestsTotal.WithLabelValues("GET", "/health", "200").Inc()
			c.JSON(statusCode, gin.H{"status": status})
		}
		metrics.HttpRequestDuration.WithLabelValues("GET", "/health").Observe(time.Since(start).Seconds())
	})

	// Import endpoint
	r.POST("/run", func(c *gin.Context) {
		start := time.Now()
		handleImport(c)
		metrics.HttpRequestDuration.WithLabelValues("POST", "/run").Observe(time.Since(start).Seconds())
	})

	// Stats endpoint
	r.GET("/stats", handleStats)

	// Prometheus metrics endpoint
	r.GET("/metrics", gin.WrapH(promhttp.Handler()))

	// Get port from environment or use default
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// Start server in goroutine
	go func() {
		log.Printf("Server starting on port %s", port)
		if err := r.Run(":" + port); err != nil {
			log.Fatalf("Failed to start server: %v", err)
		}
	}()

	// Wait for interrupt signal
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	<-quit

	log.Println("Shutting down server...")
}

func handleImport(c *gin.Context) {
	startTime := time.Now()
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Minute)
	defer cancel()

	// Record import start
	timer := prometheus.NewTimer(metrics.ImportDuration)
	defer timer.ObserveDuration()

	// Create normalizer and load reference data
	norm := normalizer.NewNormalizer()
	if err := norm.LoadReferenceData(ctx); err != nil {
		c.JSON(500, gin.H{
			"error":   "Failed to load reference data",
			"details": err.Error(),
		})
		return
	}

	// Determine number of workers (optimized for VPS)
	workers := 10
	if envWorkers := os.Getenv("WORKERS"); envWorkers != "" {
		fmt.Sscanf(envWorkers, "%d", &workers)
	}

	// Create worker pool
	pool := worker.NewWorkerPool(workers, norm)
	pool.Start(ctx)
	defer pool.Close()

	// Load JSON files
	var vehicles []models.Vehicle
	var sellers []models.Seller
	var leads []models.Lead
	var deals []models.Deal

	if err := worker.LoadJSONFile("data/vehicles.json", &vehicles); err != nil {
		c.JSON(500, gin.H{"error": "Failed to load vehicles.json", "details": err.Error()})
		return
	}

	if err := worker.LoadJSONFile("data/sellers.json", &sellers); err != nil {
		c.JSON(500, gin.H{"error": "Failed to load sellers.json", "details": err.Error()})
		return
	}

	if err := worker.LoadJSONFile("data/leads.json", &leads); err != nil {
		c.JSON(500, gin.H{"error": "Failed to load leads.json", "details": err.Error()})
		return
	}

	if err := worker.LoadJSONFile("data/deals.json", &deals); err != nil {
		c.JSON(500, gin.H{"error": "Failed to load deals.json", "details": err.Error()})
		return
	}

	// Submit jobs to worker pool
	// First insert vehicles and sellers (they are referenced by leads and deals)
	for i := range vehicles {
		pool.Submit(worker.Job{Type: worker.JobTypeVehicle, Data: &vehicles[i]})
	}

	for i := range sellers {
		pool.Submit(worker.Job{Type: worker.JobTypeSeller, Data: &sellers[i]})
	}

	// Wait for vehicles and sellers to be inserted before processing leads/deals
	// We'll reload reference data after a short wait
	go func() {
		time.Sleep(3 * time.Second)
		if err := norm.LoadReferenceData(ctx); err != nil {
			log.Printf("Warning: Failed to reload reference data: %v", err)
		}
	}()

	// Then insert leads and deals
	for i := range leads {
		pool.Submit(worker.Job{Type: worker.JobTypeLead, Data: &leads[i]})
	}

	for i := range deals {
		pool.Submit(worker.Job{Type: worker.JobTypeDeal, Data: &deals[i]})
	}

	// Close pool and wait for all jobs to complete
	pool.Close()

	// Get statistics
	stats := pool.GetStats()
	errors := pool.GetErrors()

	duration := time.Since(startTime)

	// Record metrics
	if len(errors) > 0 {
		metrics.HttpRequestsTotal.WithLabelValues("POST", "/run", "200").Inc()
	} else {
		metrics.HttpRequestsTotal.WithLabelValues("POST", "/run", "200").Inc()
	}

	response := gin.H{
		"success":  true,
		"duration": duration.String(),
		"stats":    stats,
		"errors":   len(errors),
	}

	if len(errors) > 0 {
		response["error_details"] = errors[:min(10, len(errors))] // Show first 10 errors
	}

	c.JSON(200, response)
}

func handleStats(c *gin.Context) {
	start := time.Now()
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	stats, err := db.GetStats(ctx)
	if err != nil {
		metrics.HttpRequestsTotal.WithLabelValues("GET", "/stats", "500").Inc()
		metrics.HttpRequestDuration.WithLabelValues("GET", "/stats").Observe(time.Since(start).Seconds())
		c.JSON(500, gin.H{"error": "Failed to get stats", "details": err.Error()})
		return
	}

	metrics.HttpRequestsTotal.WithLabelValues("GET", "/stats", "200").Inc()
	metrics.HttpRequestDuration.WithLabelValues("GET", "/stats").Observe(time.Since(start).Seconds())
	c.JSON(200, gin.H{"stats": stats})
}

func min(a, b int) int {
	if a < b {
		return a
	}
	return b
}
