import { randomInt } from "bun";
import { Vehicle, Lead, Deal } from "../models/models";
import {
  isValidUUID,
  isValidEmail,
  isValidPhone,
  isValidStatus,
  ValidStatuses,
  ValidSources,
  ValidDealStatuses,
} from "../validator/validator";
import { getAllVehicleIDs, getAllSellerIDs } from "../db/queries";

export class Normalizer {
  private vehicleIDs: string[] = [];
  private sellerIDs: string[] = [];

  async loadReferenceData(): Promise<void> {
    this.vehicleIDs = await getAllVehicleIDs();
    this.sellerIDs = await getAllSellerIDs();
  }

  normalizeVehicle(vehicle: Vehicle): void {
    // Validate ID
    if (!isValidUUID(vehicle.id)) {
      vehicle.id = crypto.randomUUID();
    }

    // Set "unknown" for invalid fields
    if (!vehicle.make || vehicle.make.trim() === "") {
      vehicle.make = "unknown";
    }
    if (!vehicle.model || vehicle.model.trim() === "") {
      vehicle.model = "unknown";
    }
    if (!vehicle.color || vehicle.color.trim() === "") {
      vehicle.color = "unknown";
    }
    if (!vehicle.year || vehicle.year < 1900 || vehicle.year > new Date().getFullYear() + 1) {
      vehicle.year = 2020;
    }
  }

  normalizeLead(lead: Lead): void {
    // Validate ID
    if (!isValidUUID(lead.id)) {
      lead.id = crypto.randomUUID();
    }

    // Validate email - set null if invalid
    if (lead.email && !isValidEmail(lead.email)) {
      lead.email = null;
    }

    // Validate phone - set null if invalid
    if (lead.phone && !isValidPhone(lead.phone)) {
      lead.phone = null;
    }

    // Validate status - use random if invalid
    if (!lead.status || !isValidStatus(lead.status, ValidStatuses)) {
      const randomStatus = ValidStatuses[randomInt(0, ValidStatuses.length)];
      lead.status = randomStatus;
    }

    // Validate source - use random if invalid
    if (!lead.source || !isValidStatus(lead.source, ValidSources)) {
      const randomSource = ValidSources[randomInt(0, ValidSources.length)];
      lead.source = randomSource;
    }

    // If no seller or vehicle, randomly set vehicle
    if (!lead.seller_id && !lead.vehicle_id) {
      if (this.vehicleIDs.length > 0) {
        const randomVehicleID = this.vehicleIDs[randomInt(0, this.vehicleIDs.length)];
        lead.vehicle_id = randomVehicleID;
      }
    }
  }

  normalizeDeal(deal: Deal): void {
    // Validate ID
    if (!isValidUUID(deal.id)) {
      deal.id = crypto.randomUUID();
    }

    // Validate status - use random if invalid
    if (!deal.status || !isValidStatus(deal.status, ValidDealStatuses)) {
      const randomStatus = ValidDealStatuses[randomInt(0, ValidDealStatuses.length)];
      deal.status = randomStatus;
    }

    // Every deal must have seller and vehicle - set randomly if invalid
    if (!deal.vehicle_id || !isValidUUID(deal.vehicle_id)) {
      if (this.vehicleIDs.length > 0) {
        const randomVehicleID = this.vehicleIDs[randomInt(0, this.vehicleIDs.length)];
        deal.vehicle_id = randomVehicleID;
      }
    }

    if (!deal.seller_id || !isValidUUID(deal.seller_id)) {
      if (this.sellerIDs.length > 0) {
        const randomSellerID = this.sellerIDs[randomInt(0, this.sellerIDs.length)];
        deal.seller_id = randomSellerID;
      }
    }
  }
}

