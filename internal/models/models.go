package models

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

