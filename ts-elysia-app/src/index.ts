import { Elysia } from "elysia";
import { initDB, closeDB, getPool } from "./db/db";
import { getStats } from "./db/queries";
import { handleImport } from "./controllers/importController";
import {
  register,
  httpRequestsTotal,
  httpRequestDuration,
} from "./metrics/metrics";

const PORT = process.env.PORT || 8080;

// Initialize database
initDB();

const app = new Elysia()
  // Metrics middleware
  .onBeforeHandle(({ request, path, set }) => {
    const start = Date.now();
    const method = request.method;
    const endpoint = path;

    // Store start time in context
    (set as any).startTime = start;
    (set as any).endpoint = endpoint;
    (set as any).method = method;
  })
  .onAfterHandle(({ set }) => {
    const startTime = (set as any).startTime;
    const endpoint = (set as any).endpoint || "unknown";
    const method = (set as any).method || "GET";
    const status = set.status?.toString() || "200";

    if (startTime) {
      const duration = (Date.now() - startTime) / 1000;
      httpRequestDuration.labels(method, endpoint).observe(duration);
      httpRequestsTotal.labels(method, endpoint, status).inc();
    }
  })
  // Health check endpoint
  .get("/health", async () => {
    try {
      const pool = getPool();
      await pool.query("SELECT NOW()");
      return { status: "healthy" };
    } catch (error) {
      return {
        status: "unhealthy",
        error: (error as Error).message,
      };
    }
  })
  // Stats endpoint
  .get("/stats", async () => {
    try {
      const stats = await getStats();
      return { stats };
    } catch (error) {
      return {
        error: "Failed to get stats",
        details: (error as Error).message,
      };
    }
  })
  // Import endpoint
  .post("/run", async ({ set }) => {
    try {
      const result = await handleImport();
      return result;
    } catch (error) {
      set.status = 500;
      return {
        error: "Import failed",
        details: (error as Error).message,
      };
    }
  })
  // Prometheus metrics endpoint
  .get("/metrics", async ({ set }) => {
    try {
      set.headers["Content-Type"] = register.contentType;
      return await register.metrics();
    } catch (error) {
      set.status = 500;
      return (error as Error).message;
    }
  })
  .listen(PORT);

console.log(
  `🦊 Elysia server running at http://${app.server?.hostname}:${app.server?.port}`
);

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

