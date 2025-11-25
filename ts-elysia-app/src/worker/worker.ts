import { Vehicle, Seller, Lead, Deal } from "../models/models";
import { insertVehicle, insertSeller, insertLead, insertDeal } from "../db/queries";
import { Normalizer } from "../normalizer/normalizer";
import {
  workerPoolJobsTotal,
  importRecordsTotal,
  importErrorsTotal,
} from "../metrics/metrics";

export type JobType = "vehicle" | "seller" | "lead" | "deal";

export interface Job {
  type: JobType;
  data: Vehicle | Seller | Lead | Deal;
}

export class WorkerPool {
  private workers: number;
  private jobQueue: Job[] = [];
  private processing = false;
  private normalizer: Normalizer;
  private stats: Record<string, number> = {};
  private errors: Error[] = [];
  private workerPromises: Promise<void>[] = [];

  constructor(workers: number, normalizer: Normalizer) {
    this.workers = workers;
    this.normalizer = normalizer;
  }

  async start(): Promise<void> {
    this.processing = true;
    this.workerPromises = [];

    for (let i = 0; i < this.workers; i++) {
      this.workerPromises.push(this.worker(i));
    }

    // Don't wait here - let workers run in background
    // The close() method will handle waiting
  }

  private async worker(id: number): Promise<void> {
    while (this.processing || this.jobQueue.length > 0) {
      const job = this.jobQueue.shift();
      if (!job) {
        await new Promise((resolve) => setTimeout(resolve, 10));
        continue;
      }

      try {
        await this.processJob(job);
      } catch (error) {
        this.errors.push(error as Error);
      }
    }
  }

  private async processJob(job: Job): Promise<void> {
    try {
      switch (job.type) {
        case "vehicle":
          const vehicle = job.data as Vehicle;
          this.normalizer.normalizeVehicle(vehicle);
          await insertVehicle(vehicle);
          this.incrementStat("vehicles");
          importRecordsTotal.labels("vehicle").inc();
          workerPoolJobsTotal.labels("vehicle", "success").inc();
          break;

        case "seller":
          const seller = job.data as Seller;
          await insertSeller(seller);
          this.incrementStat("sellers");
          importRecordsTotal.labels("seller").inc();
          workerPoolJobsTotal.labels("seller", "success").inc();
          break;

        case "lead":
          const lead = job.data as Lead;
          this.normalizer.normalizeLead(lead);
          await insertLead(lead);
          this.incrementStat("leads");
          importRecordsTotal.labels("lead").inc();
          workerPoolJobsTotal.labels("lead", "success").inc();
          break;

        case "deal":
          const deal = job.data as Deal;
          this.normalizer.normalizeDeal(deal);
          await insertDeal(deal);
          this.incrementStat("deals");
          importRecordsTotal.labels("deal").inc();
          workerPoolJobsTotal.labels("deal", "success").inc();
          break;
      }
    } catch (error) {
      workerPoolJobsTotal.labels(job.type, "error").inc();
      importErrorsTotal.inc();
      throw error;
    }
  }

  submit(job: Job): void {
    this.jobQueue.push(job);
  }

  async close(): Promise<void> {
    this.processing = false;
    // Wait for queue to empty
    let attempts = 0;
    while (this.jobQueue.length > 0 && attempts < 1000) {
      await new Promise((resolve) => setTimeout(resolve, 100));
      attempts++;
    }
    // Wait for all workers to finish
    await Promise.all(this.workerPromises);
  }

  private incrementStat(key: string): void {
    this.stats[key] = (this.stats[key] || 0) + 1;
  }

  getStats(): Record<string, number> {
    return { ...this.stats };
  }

  getErrors(): Error[] {
    return [...this.errors];
  }
}

export async function loadJSONFile<T>(filename: string): Promise<T> {
  const file = Bun.file(filename);
  const text = await file.text();
  return JSON.parse(text) as T;
}

