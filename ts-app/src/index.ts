import express, { Request, Response } from "express";
import { initDB, closeDB, getPool } from "./db/db";
import { getStats } from "./db/queries";
import { handleImport } from "./controllers/importController";
import {
  register,
  httpRequestsTotal,
  httpRequestDuration,
} from "./metrics/metrics";

const app = express();
const PORT = process.env.PORT || 8080;

// Initialize database
initDB();

// Middleware
app.use(express.json());

// Metrics middleware
app.use((req: Request, res: Response, next) => {
  const start = Date.now();
  const path = req.route?.path || req.path || req.url?.split("?")[0] || "unknown";
  res.on("finish", () => {
    const duration = (Date.now() - start) / 1000;
    httpRequestDuration.labels(req.method, path).observe(duration);
    httpRequestsTotal
      .labels(req.method, path, res.statusCode.toString())
      .inc();
  });
  next();
});

// Health check endpoint
app.get("/health", async (req: Request, res: Response) => {
  try {
    const pool = getPool();
    await pool.query("SELECT NOW()");
    res.json({ status: "healthy" });
  } catch (error) {
    res.status(500).json({
      status: "unhealthy",
      error: (error as Error).message,
    });
  }
});

// Stats endpoint
app.get("/stats", async (req: Request, res: Response) => {
  try {
    const stats = await getStats();
    res.json({ stats });
  } catch (error) {
    res.status(500).json({
      error: "Failed to get stats",
      details: (error as Error).message,
    });
  }
});

// Import endpoint
app.post("/run", handleImport);

// Prometheus metrics endpoint
app.get("/metrics", async (req: Request, res: Response) => {
  try {
    res.set("Content-Type", register.contentType);
    res.end(await register.metrics());
  } catch (error) {
    res.status(500).end((error as Error).message);
  }
});

// Graceful shutdown
process.on("SIGTERM", async () => {
  console.log("SIGTERM received, shutting down gracefully...");
  await closeDB();
  process.exit(0);
});

process.on("SIGINT", async () => {
  console.log("SIGINT received, shutting down gracefully...");
  await closeDB();
  process.exit(0);
});

app.listen(parseInt(PORT.toString()), () => {
  console.log(`Server running on port ${PORT}`);
});

