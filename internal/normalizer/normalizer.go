package normalizer

import (
	"context"
	"fmt"
	"math/rand"
	"time"

	"github.com/google/uuid"
	"test_performance/internal/db"
	"test_performance/internal/models"
	"test_performance/internal/validator"
)

type Normalizer struct {
	vehicleIDs []string
	sellerIDs  []string
	rand       *rand.Rand
}

func NewNormalizer() *Normalizer {
	return &Normalizer{
		rand: rand.New(rand.NewSource(time.Now().UnixNano())),
	}
}

// LoadReferenceData loads vehicle and seller IDs for random assignment
func (n *Normalizer) LoadReferenceData(ctx context.Context) error {
	var err error
	n.vehicleIDs, err = db.GetAllVehicleIDs(ctx)
	if err != nil {
		return fmt.Errorf("failed to load vehicle IDs: %w", err)
	}

	n.sellerIDs, err = db.GetAllSellerIDs(ctx)
	if err != nil {
		return fmt.Errorf("failed to load seller IDs: %w", err)
	}

	return nil
}

// NormalizeVehicle normalizes vehicle data
func (n *Normalizer) NormalizeVehicle(v *models.Vehicle) {
	// Validate ID
	if !validator.IsValidUUID(v.ID) {
		// Generate new UUID if invalid
		v.ID = uuid.New().String()
	}

	// Set "unknown" for invalid fields
	if v.Make == nil || *v.Make == "" {
		unknown := "unknown"
		v.Make = &unknown
	}
	if v.Model == nil || *v.Model == "" {
		unknown := "unknown"
		v.Model = &unknown
	}
	if v.Color == nil || *v.Color == "" {
		unknown := "unknown"
		v.Color = &unknown
	}
	if v.Year == nil || *v.Year < 1900 || *v.Year > time.Now().Year()+1 {
		year := 2020
		v.Year = &year
	}
}

// NormalizeLead normalizes lead data
func (n *Normalizer) NormalizeLead(l *models.Lead) {
	// Validate ID
	if !validator.IsValidUUID(l.ID) {
		l.ID = uuid.New().String()
	}

	// Validate email - set null if invalid
	if l.Email != nil && !validator.IsValidEmail(*l.Email) {
		l.Email = nil
	}

	// Validate phone - set null if invalid (same as email)
	if l.Phone != nil && !validator.IsValidPhone(*l.Phone) {
		l.Phone = nil
	}

	// Validate status - use random if invalid
	if l.Status == nil || !validator.IsValidStatus(*l.Status, validator.ValidStatuses) {
		randomStatus := validator.ValidStatuses[n.rand.Intn(len(validator.ValidStatuses))]
		l.Status = &randomStatus
	}

	// Validate source - use random if invalid
	if l.Source == nil || !validator.IsValidStatus(*l.Source, validator.ValidSources) {
		randomSource := validator.ValidSources[n.rand.Intn(len(validator.ValidSources))]
		l.Source = &randomSource
	}

	// If no seller or vehicle, randomly set vehicle
	if l.SellerID == nil && l.VehicleID == nil {
		if len(n.vehicleIDs) > 0 {
			randomVehicleID := n.vehicleIDs[n.rand.Intn(len(n.vehicleIDs))]
			l.VehicleID = &randomVehicleID
		}
	}
}

// NormalizeDeal normalizes deal data
func (n *Normalizer) NormalizeDeal(d *models.Deal) {
	// Validate ID
	if !validator.IsValidUUID(d.ID) {
		d.ID = uuid.New().String()
	}

	// Validate status - use random if invalid
	if d.Status == nil || !validator.IsValidStatus(*d.Status, validator.ValidDealStatuses) {
		randomStatus := validator.ValidDealStatuses[n.rand.Intn(len(validator.ValidDealStatuses))]
		d.Status = &randomStatus
	}

	// Every deal must have seller and vehicle - set randomly if invalid
	if d.VehicleID == nil || !validator.IsValidUUID(*d.VehicleID) {
		if len(n.vehicleIDs) > 0 {
			randomVehicleID := n.vehicleIDs[n.rand.Intn(len(n.vehicleIDs))]
			d.VehicleID = &randomVehicleID
		}
	}

	if d.SellerID == nil || !validator.IsValidUUID(*d.SellerID) {
		if len(n.sellerIDs) > 0 {
			randomSellerID := n.sellerIDs[n.rand.Intn(len(n.sellerIDs))]
			d.SellerID = &randomSellerID
		}
	}
}

