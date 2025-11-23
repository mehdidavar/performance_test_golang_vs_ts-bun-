package validator

import (
	"regexp"
	"strings"
)

var (
	emailRegex = regexp.MustCompile(`^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$`)
	phoneRegex = regexp.MustCompile(`^[\+]?[0-9\s\-\(\)]{10,}$`)
	uuidRegex  = regexp.MustCompile(`^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`)
)

// ValidStatuses for leads
var ValidStatuses = []string{"New", "Contacted", "Qualified", "Negotiating", "Closed", "Lost"}

// ValidSources for leads
var ValidSources = []string{"Website", "Referral", "Walk-in", "Phone", "Email", "Social Media"}

// ValidDealStatuses for deals
var ValidDealStatuses = []string{"Pending", "Approved", "Completed", "Cancelled", "In Progress"}

// IsValidEmail checks if email is valid
func IsValidEmail(email string) bool {
	if email == "" {
		return false
	}
	email = strings.TrimSpace(email)
	return emailRegex.MatchString(email)
}

// IsValidPhone checks if phone is valid
func IsValidPhone(phone string) bool {
	if phone == "" {
		return false
	}
	phone = strings.TrimSpace(phone)
	return phoneRegex.MatchString(phone)
}

// IsValidUUID checks if string is a valid UUID
func IsValidUUID(id string) bool {
	if id == "" {
		return false
	}
	return uuidRegex.MatchString(strings.ToLower(id))
}

// IsValidStatus checks if status is in valid list
func IsValidStatus(status string, validList []string) bool {
	if status == "" {
		return false
	}
	for _, v := range validList {
		if strings.EqualFold(status, v) {
			return true
		}
	}
	return false
}

// GetRandomStatus returns a random valid status
func GetRandomStatus(validList []string) string {
	if len(validList) == 0 {
		return ""
	}
	// Simple hash-based selection for consistency
	return validList[0] // In production, use proper random
}

