package db

import (
	"context"
	"fmt"
	"time"

	"test_performance/internal/models"
)

// InsertVehicle inserts a vehicle into the database
func InsertVehicle(ctx context.Context, v *models.Vehicle) error {
	query := `
		INSERT INTO vehicles (id, vin, make, model, year, color, price, mileage, is_complete, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
		ON CONFLICT (id) DO UPDATE SET
			vin = EXCLUDED.vin,
			make = EXCLUDED.make,
			model = EXCLUDED.model,
			year = EXCLUDED.year,
			color = EXCLUDED.color,
			price = EXCLUDED.price,
			mileage = EXCLUDED.mileage,
			is_complete = EXCLUDED.is_complete,
			updated_at = EXCLUDED.updated_at
	`
	now := time.Now()
	_, err := Pool.Exec(ctx, query,
		v.ID, v.VIN, v.Make, v.Model, v.Year, v.Color, v.Price, v.Mileage, v.IsComplete, now, now)
	return err
}

// InsertSeller inserts a seller into the database
func InsertSeller(ctx context.Context, s *models.Seller) error {
	query := `
		INSERT INTO sellers (id, name, email, phone, address, company, is_complete, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
		ON CONFLICT (id) DO UPDATE SET
			name = EXCLUDED.name,
			email = EXCLUDED.email,
			phone = EXCLUDED.phone,
			address = EXCLUDED.address,
			company = EXCLUDED.company,
			is_complete = EXCLUDED.is_complete,
			updated_at = EXCLUDED.updated_at
	`
	now := time.Now()
	_, err := Pool.Exec(ctx, query,
		s.ID, s.Name, s.Email, s.Phone, s.Address, s.Company, s.IsComplete, now, now)
	return err
}

// InsertLead inserts a lead into the database
func InsertLead(ctx context.Context, l *models.Lead) error {
	query := `
		INSERT INTO leads (id, seller_id, vehicle_id, name, email, phone, status, source, is_complete, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
		ON CONFLICT (id) DO UPDATE SET
			seller_id = EXCLUDED.seller_id,
			vehicle_id = EXCLUDED.vehicle_id,
			name = EXCLUDED.name,
			email = EXCLUDED.email,
			phone = EXCLUDED.phone,
			status = EXCLUDED.status,
			source = EXCLUDED.source,
			is_complete = EXCLUDED.is_complete,
			updated_at = EXCLUDED.updated_at
	`
	now := time.Now()
	_, err := Pool.Exec(ctx, query,
		l.ID, l.SellerID, l.VehicleID, l.Name, l.Email, l.Phone, l.Status, l.Source, l.IsComplete, now, now)
	return err
}

// InsertDeal inserts a deal into the database
func InsertDeal(ctx context.Context, d *models.Deal) error {
	query := `
		INSERT INTO deals (id, vehicle_id, seller_id, amount, status, date, notes, is_complete, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
		ON CONFLICT (id) DO UPDATE SET
			vehicle_id = EXCLUDED.vehicle_id,
			seller_id = EXCLUDED.seller_id,
			amount = EXCLUDED.amount,
			status = EXCLUDED.status,
			date = EXCLUDED.date,
			notes = EXCLUDED.notes,
			is_complete = EXCLUDED.is_complete,
			updated_at = EXCLUDED.updated_at
	`
	now := time.Now()
	_, err := Pool.Exec(ctx, query,
		d.ID, d.VehicleID, d.SellerID, d.Amount, d.Status, d.Date, d.Notes, d.IsComplete, now, now)
	return err
}

// GetRandomVehicleID returns a random vehicle ID from the database
func GetRandomVehicleID(ctx context.Context) (string, error) {
	var id string
	query := `SELECT id FROM vehicles ORDER BY RANDOM() LIMIT 1`
	err := Pool.QueryRow(ctx, query).Scan(&id)
	return id, err
}

// GetRandomSellerID returns a random seller ID from the database
func GetRandomSellerID(ctx context.Context) (string, error) {
	var id string
	query := `SELECT id FROM sellers ORDER BY RANDOM() LIMIT 1`
	err := Pool.QueryRow(ctx, query).Scan(&id)
	return id, err
}

// GetAllVehicleIDs returns all vehicle IDs
func GetAllVehicleIDs(ctx context.Context) ([]string, error) {
	rows, err := Pool.Query(ctx, `SELECT id FROM vehicles`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var ids []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		ids = append(ids, id)
	}
	return ids, rows.Err()
}

// GetAllSellerIDs returns all seller IDs
func GetAllSellerIDs(ctx context.Context) ([]string, error) {
	rows, err := Pool.Query(ctx, `SELECT id FROM sellers`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var ids []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		ids = append(ids, id)
	}
	return ids, rows.Err()
}

// GetStats returns import statistics
func GetStats(ctx context.Context) (map[string]int64, error) {
	stats := make(map[string]int64)

	var count int64
	queries := map[string]string{
		"vehicles": "SELECT COUNT(*) FROM vehicles",
		"sellers":  "SELECT COUNT(*) FROM sellers",
		"leads":    "SELECT COUNT(*) FROM leads",
		"deals":    "SELECT COUNT(*) FROM deals",
	}

	for key, query := range queries {
		if err := Pool.QueryRow(ctx, query).Scan(&count); err != nil {
			return nil, fmt.Errorf("failed to get %s count: %w", key, err)
		}
		stats[key] = count
	}

	return stats, nil
}

