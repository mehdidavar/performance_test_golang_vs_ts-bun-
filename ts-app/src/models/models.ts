export interface Vehicle {
  id: string;
  vin: string;
  make?: string | null;
  model?: string | null;
  year?: number | null;
  color?: string | null;
  price?: number | null;
  mileage?: number | null;
  is_complete: boolean;
}

export interface Seller {
  id: string;
  name?: string | null;
  email?: string | null;
  phone?: string | null;
  address?: string | null;
  company?: string | null;
  is_complete: boolean;
}

export interface Lead {
  id: string;
  seller_id?: string | null;
  vehicle_id?: string | null;
  name?: string | null;
  email?: string | null;
  phone?: string | null;
  status?: string | null;
  source?: string | null;
  is_complete: boolean;
}

export interface Deal {
  id: string;
  vehicle_id?: string | null;
  seller_id?: string | null;
  amount?: number | null;
  status?: string | null;
  date?: string | null;
  notes?: string | null;
  is_complete: boolean;
}

