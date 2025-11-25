import { Vehicle, Seller, Lead, Deal } from "../models/models";
import { getPool } from "./db";

const pool = getPool();

export async function insertVehicle(vehicle: Vehicle): Promise<void> {
  const query = `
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
  `;
  const now = new Date();
  await pool.query(query, [
    vehicle.id,
    vehicle.vin,
    vehicle.make,
    vehicle.model,
    vehicle.year,
    vehicle.color,
    vehicle.price,
    vehicle.mileage,
    vehicle.is_complete,
    now,
    now,
  ]);
}

export async function insertSeller(seller: Seller): Promise<void> {
  const query = `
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
  `;
  const now = new Date();
  await pool.query(query, [
    seller.id,
    seller.name,
    seller.email,
    seller.phone,
    seller.address,
    seller.company,
    seller.is_complete,
    now,
    now,
  ]);
}

export async function insertLead(lead: Lead): Promise<void> {
  const query = `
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
  `;
  const now = new Date();
  await pool.query(query, [
    lead.id,
    lead.seller_id,
    lead.vehicle_id,
    lead.name,
    lead.email,
    lead.phone,
    lead.status,
    lead.source,
    lead.is_complete,
    now,
    now,
  ]);
}

export async function insertDeal(deal: Deal): Promise<void> {
  const query = `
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
  `;
  const now = new Date();
  await pool.query(query, [
    deal.id,
    deal.vehicle_id,
    deal.seller_id,
    deal.amount,
    deal.status,
    deal.date,
    deal.notes,
    deal.is_complete,
    now,
    now,
  ]);
}

export async function getAllVehicleIDs(): Promise<string[]> {
  const result = await pool.query("SELECT id FROM vehicles");
  return result.rows.map((row: any) => row.id);
}

export async function getAllSellerIDs(): Promise<string[]> {
  const result = await pool.query("SELECT id FROM sellers");
  return result.rows.map((row: any) => row.id);
}

export async function getStats(): Promise<Record<string, number>> {
  const stats: Record<string, number> = {};

  const queries = {
    vehicles: "SELECT COUNT(*) as count FROM vehicles",
    sellers: "SELECT COUNT(*) as count FROM sellers",
    leads: "SELECT COUNT(*) as count FROM leads",
    deals: "SELECT COUNT(*) as count FROM deals",
  };

  for (const [key, query] of Object.entries(queries)) {
    const result = await pool.query(query);
    stats[key] = parseInt(result.rows[0].count);
  }

  return stats;
}

