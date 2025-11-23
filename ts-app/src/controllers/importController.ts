import { Request, Response } from "express";
import { Normalizer } from "../normalizer/normalizer";
import { WorkerPool } from "../worker/worker";
import { loadJSONFile } from "../worker/worker";
import { Vehicle, Seller, Lead, Deal } from "../models/models";
import { importDuration } from "../metrics/metrics";

export async function handleImport(req: Request, res: Response): Promise<void> {
  const startTime = Date.now();
  const timer = importDuration.startTimer();

  try {
    // Create normalizer and load reference data
    const normalizer = new Normalizer();
    await normalizer.loadReferenceData();

    // Determine number of workers
    const workers = parseInt(process.env.WORKERS || "10");

    // Create worker pool
    const pool = new WorkerPool(workers, normalizer);

    // Load JSON files
    const dataPath = process.env.DATA_PATH || "data";
    const vehicles: Vehicle[] = await loadJSONFile(`${dataPath}/vehicles.json`);
    const sellers: Seller[] = await loadJSONFile(`${dataPath}/sellers.json`);
    const leads: Lead[] = await loadJSONFile(`${dataPath}/leads.json`);
    const deals: Deal[] = await loadJSONFile(`${dataPath}/deals.json`);

    // Start worker pool
    await pool.start();

    // Submit jobs - first vehicles and sellers
    for (const vehicle of vehicles) {
      pool.submit({ type: "vehicle", data: vehicle });
    }

    for (const seller of sellers) {
      pool.submit({ type: "seller", data: seller });
    }

    // Wait a bit for vehicles and sellers to be inserted
    await new Promise((resolve) => setTimeout(resolve, 3000));

    // Reload reference data
    await normalizer.loadReferenceData();

    // Then submit leads and deals
    for (const lead of leads) {
      pool.submit({ type: "lead", data: lead });
    }

    for (const deal of deals) {
      pool.submit({ type: "deal", data: deal });
    }

    // Close pool and wait for completion
    await pool.close();

    // Get statistics
    const stats = pool.getStats();
    const errors = pool.getErrors();
    const duration = ((Date.now() - startTime) / 1000).toFixed(2) + "s";

    const response: any = {
      success: true,
      duration,
      stats,
      errors: errors.length,
    };

    if (errors.length > 0) {
      response.error_details = errors.slice(0, 10).map((e) => e.message);
    }

    timer();
    res.json(response);
  } catch (error) {
    timer();
    res.status(500).json({
      error: "Import failed",
      details: (error as Error).message,
    });
  }
}

