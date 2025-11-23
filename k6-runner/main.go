package main

import (
	"context"
	"fmt"
	"log"
	"os"
	"os/exec"
	"time"

	"github.com/gin-gonic/gin"
)

type TestRequest struct {
	TestType string `json:"test_type"` // go, ts, or both
}

type TestResponse struct {
	Success   bool   `json:"success"`
	Message   string `json:"message"`
	TestType  string `json:"test_type"`
	StartedAt string `json:"started_at"`
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8082"
	}

	r := gin.Default()

	// Health check
	r.GET("/health", func(c *gin.Context) {
		c.JSON(200, gin.H{"status": "healthy"})
	})

	// Run test endpoint
	r.POST("/run-test", func(c *gin.Context) {
		var req TestRequest
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(400, gin.H{"error": "Invalid request", "details": err.Error()})
			return
		}

		if req.TestType == "" {
			req.TestType = "both"
		}

		// Validate test type
		if req.TestType != "go" && req.TestType != "ts" && req.TestType != "both" {
			c.JSON(400, gin.H{"error": "Invalid test_type. Must be 'go', 'ts', or 'both'"})
			return
		}

		// Run test in background
		go runK6Test(req.TestType)

		c.JSON(200, TestResponse{
			Success:   true,
			Message:   fmt.Sprintf("K6 test for %s started", req.TestType),
			TestType:  req.TestType,
			StartedAt: time.Now().Format(time.RFC3339),
		})
	})

	// Get available tests
	r.GET("/tests", func(c *gin.Context) {
		c.JSON(200, gin.H{
			"available_tests": []string{"go", "ts", "both"},
			"endpoint":        "/run-test",
			"method":          "POST",
			"body":            `{"test_type": "go|ts|both"}`,
		})
	})

	log.Printf("K6 Test Runner API starting on port %s", port)
	if err := r.Run(":" + port); err != nil {
		log.Fatalf("Failed to start server: %v", err)
	}
}

func runK6Test(testType string) {
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Minute)
	defer cancel()

	var script string
	switch testType {
	case "go":
		script = "/scripts/test-go-app.js"
	case "ts":
		script = "/scripts/test-ts-app.js"
	default:
		script = "/scripts/test-both-apps.js"
	}

	composeDir := os.Getenv("COMPOSE_DIR")
	if composeDir == "" {
		composeDir = "/workspace"
	}

	// Check if k6 container is running
	checkRunning := exec.CommandContext(ctx, "docker", "ps", "-q", "-f", "name=test_performance_k6")
	runningOutput, _ := checkRunning.Output()
	
	if len(runningOutput) == 0 {
		// Check if container exists but is stopped
		checkAll := exec.CommandContext(ctx, "docker", "ps", "-a", "-q", "-f", "name=test_performance_k6")
		allOutput, _ := checkAll.Output()
		
		if len(allOutput) > 0 {
			// Container exists but not running, start it
			log.Printf("Starting existing k6 container...")
			startCmd := exec.CommandContext(ctx, "docker", "start", "test_performance_k6")
			if err := startCmd.Run(); err != nil {
				log.Printf("Failed to start k6 container: %v", err)
				return
			}
			time.Sleep(2 * time.Second)
		} else {
			// Container doesn't exist, create it using docker run (one-time, will be removed after)
			log.Printf("Creating k6 container for test...")
			runCmd := exec.CommandContext(ctx, "docker", "run", "--rm",
				"--name", "test_performance_k6_temp",
				"--network", "test_performance_network",
				"-e", "K6_PROMETHEUS_RW_SERVER_URL=http://prometheus:9090/api/v1/write",
				"-v", composeDir+"/k6/scripts:/scripts:ro",
				"grafana/k6:latest",
				"run",
				"--out", "experimental-prometheus-rw=namespace=k6,serverUrl=http://prometheus:9090/api/v1/write",
				script)
			
			output, err := runCmd.CombinedOutput()
			if err != nil {
				log.Printf("K6 test failed: %v\nOutput: %s", err, string(output))
				return
			}
			log.Printf("K6 test completed for %s\nOutput: %s", testType, string(output))
			return
		}
	}

	// Use docker exec to run test in existing k6 container
	cmd := exec.CommandContext(ctx, "docker", "exec",
		"-e", "K6_PROMETHEUS_RW_SERVER_URL=http://prometheus:9090/api/v1/write",
		"test_performance_k6",
		"k6", "run",
		"--out", "experimental-prometheus-rw=namespace=k6,serverUrl=http://prometheus:9090/api/v1/write",
		script)

	output, err := cmd.CombinedOutput()
	if err != nil {
		log.Printf("K6 test failed: %v\nOutput: %s", err, string(output))
		return
	}

	log.Printf("K6 test completed for %s\nOutput: %s", testType, string(output))
}

