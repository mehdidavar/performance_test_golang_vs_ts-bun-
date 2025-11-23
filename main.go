package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"math/rand"
	"os"
	"strings"
	"time"

	"github.com/google/uuid"
)

// Vehicle represents a vehicle entity
type Vehicle struct {
	ID          string  `json:"id"`
	VIN         string  `json:"vin"`
	Make        *string `json:"make,omitempty"`
	Model       *string `json:"model,omitempty"`
	Year        *int    `json:"year,omitempty"`
	Color       *string `json:"color,omitempty"`
	Price       *float64 `json:"price,omitempty"`
	Mileage     *int    `json:"mileage,omitempty"`
	IsComplete  bool    `json:"is_complete"`
}

// Seller represents a seller entity
type Seller struct {
	ID          string  `json:"id"`
	Name        *string `json:"name,omitempty"`
	Email       *string `json:"email,omitempty"`
	Phone       *string `json:"phone,omitempty"`
	Address     *string `json:"address,omitempty"`
	Company     *string `json:"company,omitempty"`
	IsComplete  bool    `json:"is_complete"`
}

// Lead represents a lead entity
type Lead struct {
	ID          string  `json:"id"`
	SellerID    *string `json:"seller_id,omitempty"`
	VehicleID   *string `json:"vehicle_id,omitempty"`
	Name        *string `json:"name,omitempty"`
	Email       *string `json:"email,omitempty"`
	Phone       *string `json:"phone,omitempty"`
	Status      *string `json:"status,omitempty"`
	Source      *string `json:"source,omitempty"`
	IsComplete  bool    `json:"is_complete"`
}

// Deal represents a deal entity
type Deal struct {
	ID          string  `json:"id"`
	VehicleID   *string `json:"vehicle_id,omitempty"`
	SellerID    *string `json:"seller_id,omitempty"`
	Amount      *float64 `json:"amount,omitempty"`
	Status      *string `json:"status,omitempty"`
	Date        *string `json:"date,omitempty"`
	Notes       *string `json:"notes,omitempty"`
	IsComplete  bool    `json:"is_complete"`
}

var (
	makes = []string{"Toyota", "Honda", "Ford", "Chevrolet", "BMW", "Mercedes", "Audi", "Tesla", "Nissan", "Hyundai"}
	models = []string{"Camry", "Accord", "F-150", "Silverado", "3 Series", "C-Class", "A4", "Model 3", "Altima", "Elantra"}
	colors = []string{"Black", "White", "Silver", "Red", "Blue", "Gray", "Green", "Brown"}
	statuses = []string{"New", "Contacted", "Qualified", "Negotiating", "Closed", "Lost"}
	sources = []string{"Website", "Referral", "Walk-in", "Phone", "Email", "Social Media"}
	dealStatuses = []string{"Pending", "Approved", "Completed", "Cancelled", "In Progress"}
)

func generateVIN() string {
	// VIN format: 17 characters, can contain numbers and letters
	chars := "ABCDEFGHJKLMNPRSTUVWXYZ0123456789"
	vin := make([]byte, 17)
	for i := range vin {
		vin[i] = chars[rand.Intn(len(chars))]
	}
	return string(vin)
}

func randomString(slice []string) *string {
	if rand.Float64() < 0.3 { // 30% chance to be nil (incomplete)
		return nil
	}
	val := slice[rand.Intn(len(slice))]
	return &val
}

func randomInt(min, max int) *int {
	if rand.Float64() < 0.3 { // 30% chance to be nil
		return nil
	}
	val := min + rand.Intn(max-min+1)
	return &val
}

func randomFloat64(min, max float64) *float64 {
	if rand.Float64() < 0.3 { // 30% chance to be nil
		return nil
	}
	val := min + rand.Float64()*(max-min)
	return &val
}

func isCompleteVehicle(v Vehicle) bool {
	return v.Make != nil && v.Model != nil && v.Year != nil && v.Color != nil
}

func isCompleteSeller(s Seller) bool {
	return s.Name != nil && s.Email != nil && s.Phone != nil
}

func isCompleteLead(l Lead) bool {
	return l.Name != nil && (l.SellerID != nil || l.VehicleID != nil)
}

func isCompleteDeal(d Deal) bool {
	return d.VehicleID != nil && d.SellerID != nil && d.Amount != nil
}

func generateVehicles(count int) ([]Vehicle, int) {
	vehicles := make([]Vehicle, count)
	completeCount := 0
	
	for i := 0; i < count; i++ {
		vehicle := Vehicle{
			ID:  uuid.New().String(),
			VIN: generateVIN(),
		}
		
		vehicle.Make = randomString(makes)
		vehicle.Model = randomString(models)
		vehicle.Year = randomInt(2015, 2024)
		vehicle.Color = randomString(colors)
		vehicle.Price = randomFloat64(15000, 80000)
		vehicle.Mileage = randomInt(0, 100000)
		
		vehicle.IsComplete = isCompleteVehicle(vehicle)
		if vehicle.IsComplete {
			completeCount++
		}
		
		vehicles[i] = vehicle
	}
	
	return vehicles, completeCount
}

func generateSellers(count int) ([]Seller, int) {
	sellers := make([]Seller, count)
	completeCount := 0
	
	for i := 0; i < count; i++ {
		seller := Seller{
			ID: uuid.New().String(),
		}
		
		name := fmt.Sprintf("Seller %d", i+1)
		seller.Name = randomString([]string{name})
		email := fmt.Sprintf("seller%d@example.com", i+1)
		seller.Email = randomString([]string{email})
		phone := fmt.Sprintf("+1-555-%04d", rand.Intn(10000))
		seller.Phone = randomString([]string{phone})
		address := fmt.Sprintf("%d Main St, City %d", rand.Intn(9999)+1, i+1)
		seller.Address = randomString([]string{address})
		company := fmt.Sprintf("Company %d", i+1)
		seller.Company = randomString([]string{company})
		
		seller.IsComplete = isCompleteSeller(seller)
		if seller.IsComplete {
			completeCount++
		}
		
		sellers[i] = seller
	}
	
	return sellers, completeCount
}

func generateLeads(count int, vehicles []Vehicle, sellers []Seller) ([]Lead, int) {
	leads := make([]Lead, count)
	completeCount := 0
	
	for i := 0; i < count; i++ {
		lead := Lead{
			ID: uuid.New().String(),
		}
		
		// Lead can attach to seller OR vehicle (or both, or neither)
		attachType := rand.Intn(4) // 0: none, 1: seller, 2: vehicle, 3: both
		
		if attachType == 1 || attachType == 3 {
			if len(sellers) > 0 {
				sellerID := sellers[rand.Intn(len(sellers))].ID
				lead.SellerID = &sellerID
			}
		}
		
		if attachType == 2 || attachType == 3 {
			if len(vehicles) > 0 {
				vehicleID := vehicles[rand.Intn(len(vehicles))].ID
				lead.VehicleID = &vehicleID
			}
		}
		
		name := fmt.Sprintf("Lead %d", i+1)
		lead.Name = randomString([]string{name})
		email := fmt.Sprintf("lead%d@example.com", i+1)
		lead.Email = randomString([]string{email})
		phone := fmt.Sprintf("+1-555-%04d", rand.Intn(10000))
		lead.Phone = randomString([]string{phone})
		lead.Status = randomString(statuses)
		lead.Source = randomString(sources)
		
		lead.IsComplete = isCompleteLead(lead)
		if lead.IsComplete {
			completeCount++
		}
		
		leads[i] = lead
	}
	
	return leads, completeCount
}

func generateDeals(count int, vehicles []Vehicle, sellers []Seller) ([]Deal, int) {
	deals := make([]Deal, count)
	completeCount := 0
	
	for i := 0; i < count; i++ {
		deal := Deal{
			ID: uuid.New().String(),
		}
		
		// Deal may attach to vehicle and seller with an id
		if len(vehicles) > 0 && rand.Float64() < 0.8 { // 80% chance to attach vehicle
			vehicleID := vehicles[rand.Intn(len(vehicles))].ID
			deal.VehicleID = &vehicleID
		}
		
		if len(sellers) > 0 && rand.Float64() < 0.8 { // 80% chance to attach seller
			sellerID := sellers[rand.Intn(len(sellers))].ID
			deal.SellerID = &sellerID
		}
		
		deal.Amount = randomFloat64(10000, 100000)
		deal.Status = randomString(dealStatuses)
		date := time.Now().AddDate(0, 0, -rand.Intn(365)).Format("2006-01-02")
		deal.Date = randomString([]string{date})
		notes := fmt.Sprintf("Deal notes for deal %d", i+1)
		deal.Notes = randomString([]string{notes})
		
		deal.IsComplete = isCompleteDeal(deal)
		if deal.IsComplete {
			completeCount++
		}
		
		deals[i] = deal
	}
	
	return deals, completeCount
}

func saveJSON(filename string, data interface{}) error {
	file, err := os.Create(filename)
	if err != nil {
		return err
	}
	defer file.Close()
	
	encoder := json.NewEncoder(file)
	encoder.SetIndent("", "  ")
	return encoder.Encode(data)
}

func main() {
	var count = flag.Int("count", 100, "Number of records to generate for each entity")
	var outputDir = flag.String("output", "data", "Output directory for JSON files")
	var suffix = flag.String("suffix", "", "Suffix to append to filenames (e.g., '_small', '_large')")
	var multi = flag.Bool("multi", false, "Generate multiple datasets with different sizes")
	flag.Parse()
	
	rand.Seed(time.Now().UnixNano())
	
	// Create output directory if it doesn't exist
	if err := os.MkdirAll(*outputDir, 0755); err != nil {
		fmt.Printf("Error creating output directory: %v\n", err)
		os.Exit(1)
	}
	
	if *multi {
		generateMultipleDatasets(*outputDir)
		return
	}
	
	generateDataset(*count, *outputDir, *suffix)
}

func generateDataset(count int, outputDir, suffix string) {
	fmt.Println("Generating dummy data...")
	fmt.Printf("Count per entity: %d\n", count)
	if suffix != "" {
		fmt.Printf("File suffix: %s\n", suffix)
	}
	fmt.Println()
	
	// Generate vehicles
	vehicles, vehicleComplete := generateVehicles(count)
	vehiclesFile := fmt.Sprintf("%s/vehicles%s.json", outputDir, suffix)
	if err := saveJSON(vehiclesFile, vehicles); err != nil {
		fmt.Printf("Error saving %s: %v\n", vehiclesFile, err)
		os.Exit(1)
	}
	fmt.Printf("✓ Generated %d vehicles (%d complete, %d incomplete)\n", 
		len(vehicles), vehicleComplete, len(vehicles)-vehicleComplete)
	
	// Generate sellers
	sellers, sellerComplete := generateSellers(count)
	sellersFile := fmt.Sprintf("%s/sellers%s.json", outputDir, suffix)
	if err := saveJSON(sellersFile, sellers); err != nil {
		fmt.Printf("Error saving %s: %v\n", sellersFile, err)
		os.Exit(1)
	}
	fmt.Printf("✓ Generated %d sellers (%d complete, %d incomplete)\n", 
		len(sellers), sellerComplete, len(sellers)-sellerComplete)
	
	// Generate leads (can attach to sellers or vehicles)
	leads, leadComplete := generateLeads(count, vehicles, sellers)
	leadsFile := fmt.Sprintf("%s/leads%s.json", outputDir, suffix)
	if err := saveJSON(leadsFile, leads); err != nil {
		fmt.Printf("Error saving %s: %v\n", leadsFile, err)
		os.Exit(1)
	}
	fmt.Printf("✓ Generated %d leads (%d complete, %d incomplete)\n", 
		len(leads), leadComplete, len(leads)-leadComplete)
	
	// Generate deals (attaches to vehicle and seller with id)
	deals, dealComplete := generateDeals(count, vehicles, sellers)
	dealsFile := fmt.Sprintf("%s/deals%s.json", outputDir, suffix)
	if err := saveJSON(dealsFile, deals); err != nil {
		fmt.Printf("Error saving %s: %v\n", dealsFile, err)
		os.Exit(1)
	}
	fmt.Printf("✓ Generated %d deals (%d complete, %d incomplete)\n", 
		len(deals), dealComplete, len(deals)-dealComplete)
	
	// Summary
	totalRecords := len(vehicles) + len(sellers) + len(leads) + len(deals)
	totalComplete := vehicleComplete + sellerComplete + leadComplete + dealComplete
	totalIncomplete := totalRecords - totalComplete
	
	fmt.Println("\n" + strings.Repeat("=", 50))
	fmt.Println("SUMMARY")
	fmt.Println(strings.Repeat("=", 50))
	fmt.Printf("Total records generated: %d\n", totalRecords)
	fmt.Printf("Complete records: %d (%.1f%%)\n", 
		totalComplete, float64(totalComplete)/float64(totalRecords)*100)
	fmt.Printf("Incomplete records: %d (%.1f%%)\n", 
		totalIncomplete, float64(totalIncomplete)/float64(totalRecords)*100)
	fmt.Printf("\nFiles saved in %s/ directory:\n", outputDir)
	fmt.Printf("  - vehicles%s.json\n", suffix)
	fmt.Printf("  - sellers%s.json\n", suffix)
	fmt.Printf("  - leads%s.json\n", suffix)
	fmt.Printf("  - deals%s.json\n", suffix)
}

func generateMultipleDatasets(outputDir string) {
	// Define different dataset sizes for performance testing
	datasets := []struct {
		name  string
		count int
		suffix string
	}{
		{"Small", 100, "_small"},
		{"Medium", 500, "_medium"},
		{"Large", 1000, "_large"},
		{"XLarge", 5000, "_xlarge"},
		{"XXLarge", 10000, "_xxlarge"},
	}
	
	fmt.Println("Generating multiple datasets for performance testing...")
	fmt.Println(strings.Repeat("=", 60))
	
	totalStartTime := time.Now()
	
	for i, dataset := range datasets {
		fmt.Printf("\n[%d/%d] Generating %s dataset (%d records per entity)...\n", 
			i+1, len(datasets), dataset.name, dataset.count)
		fmt.Println(strings.Repeat("-", 60))
		
		startTime := time.Now()
		generateDataset(dataset.count, outputDir, dataset.suffix)
		duration := time.Since(startTime)
		
		fmt.Printf("✓ %s dataset completed in %s\n", dataset.name, duration)
	}
	
	totalDuration := time.Since(totalStartTime)
	
	fmt.Println("\n" + strings.Repeat("=", 60))
	fmt.Println("ALL DATASETS GENERATED")
	fmt.Println(strings.Repeat("=", 60))
	fmt.Printf("Total time: %s\n", totalDuration)
	fmt.Printf("\nGenerated datasets:\n")
	for _, dataset := range datasets {
		fmt.Printf("  - %s: %d records per entity (suffix: %s)\n", 
			dataset.name, dataset.count, dataset.suffix)
	}
	fmt.Printf("\nAll files saved in %s/ directory\n", outputDir)
}

