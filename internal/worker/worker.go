package worker

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"sync"
	"time"

	"test_performance/internal/db"
	"test_performance/internal/metrics"
	"test_performance/internal/models"
	"test_performance/internal/normalizer"
)

type JobType string

const (
	JobTypeVehicle JobType = "vehicle"
	JobTypeSeller  JobType = "seller"
	JobTypeLead    JobType = "lead"
	JobTypeDeal    JobType = "deal"
)

type Job struct {
	Type JobType
	Data interface{}
}

type WorkerPool struct {
	workers     int
	jobQueue    chan Job
	normalizer  *normalizer.Normalizer
	wg          sync.WaitGroup
	mu          sync.Mutex
	stats       map[string]int
	errors      []error
}

func NewWorkerPool(workers int, norm *normalizer.Normalizer) *WorkerPool {
	return &WorkerPool{
		workers:    workers,
		jobQueue:   make(chan Job, workers*2),
		normalizer: norm,
		stats:      make(map[string]int),
		errors:     make([]error, 0),
	}
}

func (wp *WorkerPool) Start(ctx context.Context) {
	for i := 0; i < wp.workers; i++ {
		wp.wg.Add(1)
		go wp.worker(ctx, i)
	}
}

func (wp *WorkerPool) worker(ctx context.Context, id int) {
	defer wp.wg.Done()

	for {
		select {
		case <-ctx.Done():
			return
		case job, ok := <-wp.jobQueue:
			if !ok {
				return
			}
			wp.processJob(ctx, job)
		}
	}
}

func (wp *WorkerPool) processJob(ctx context.Context, job Job) {
	ctx, cancel := context.WithTimeout(ctx, 30*time.Second)
	defer cancel()

	var err error

	switch job.Type {
	case JobTypeVehicle:
		vehicle := job.Data.(*models.Vehicle)
		wp.normalizer.NormalizeVehicle(vehicle)
		err = db.InsertVehicle(ctx, vehicle)
		if err == nil {
			wp.incrementStat("vehicles")
			metrics.ImportRecordsTotal.WithLabelValues("vehicle").Inc()
			metrics.WorkerPoolJobsTotal.WithLabelValues("vehicle", "success").Inc()
		} else {
			metrics.WorkerPoolJobsTotal.WithLabelValues("vehicle", "error").Inc()
			metrics.ImportErrorsTotal.Inc()
		}

	case JobTypeSeller:
		seller := job.Data.(*models.Seller)
		err = db.InsertSeller(ctx, seller)
		if err == nil {
			wp.incrementStat("sellers")
			metrics.ImportRecordsTotal.WithLabelValues("seller").Inc()
			metrics.WorkerPoolJobsTotal.WithLabelValues("seller", "success").Inc()
		} else {
			metrics.WorkerPoolJobsTotal.WithLabelValues("seller", "error").Inc()
			metrics.ImportErrorsTotal.Inc()
		}

	case JobTypeLead:
		lead := job.Data.(*models.Lead)
		wp.normalizer.NormalizeLead(lead)
		err = db.InsertLead(ctx, lead)
		if err == nil {
			wp.incrementStat("leads")
			metrics.ImportRecordsTotal.WithLabelValues("lead").Inc()
			metrics.WorkerPoolJobsTotal.WithLabelValues("lead", "success").Inc()
		} else {
			metrics.WorkerPoolJobsTotal.WithLabelValues("lead", "error").Inc()
			metrics.ImportErrorsTotal.Inc()
		}

	case JobTypeDeal:
		deal := job.Data.(*models.Deal)
		wp.normalizer.NormalizeDeal(deal)
		err = db.InsertDeal(ctx, deal)
		if err == nil {
			wp.incrementStat("deals")
			metrics.ImportRecordsTotal.WithLabelValues("deal").Inc()
			metrics.WorkerPoolJobsTotal.WithLabelValues("deal", "success").Inc()
		} else {
			metrics.WorkerPoolJobsTotal.WithLabelValues("deal", "error").Inc()
			metrics.ImportErrorsTotal.Inc()
		}
	}

	if err != nil {
		wp.mu.Lock()
		wp.errors = append(wp.errors, fmt.Errorf("%s job failed: %w", job.Type, err))
		wp.mu.Unlock()
	}
}

func (wp *WorkerPool) incrementStat(key string) {
	wp.mu.Lock()
	wp.stats[key]++
	wp.mu.Unlock()
}

func (wp *WorkerPool) Submit(job Job) {
	wp.jobQueue <- job
}

func (wp *WorkerPool) Close() {
	close(wp.jobQueue)
	wp.wg.Wait()
}

func (wp *WorkerPool) GetStats() map[string]int {
	wp.mu.Lock()
	defer wp.mu.Unlock()
	stats := make(map[string]int)
	for k, v := range wp.stats {
		stats[k] = v
	}
	return stats
}

func (wp *WorkerPool) GetErrors() []error {
	wp.mu.Lock()
	defer wp.mu.Unlock()
	return wp.errors
}

// LoadJSONFile loads and parses a JSON file
func LoadJSONFile(filename string, target interface{}) error {
	data, err := os.ReadFile(filename)
	if err != nil {
		return fmt.Errorf("failed to read file %s: %w", filename, err)
	}

	if err := json.Unmarshal(data, target); err != nil {
		return fmt.Errorf("failed to parse JSON from %s: %w", filename, err)
	}

	return nil
}

