import { Pool, PoolConfig } from "pg";

let pool: Pool | null = null;

export function initDB(): Pool {
  if (pool) {
    return pool;
  }

  const config: PoolConfig = {
    host: process.env.DB_HOST || "localhost",
    port: parseInt(process.env.DB_PORT || "5433"),
    user: process.env.DB_USER || "test_perf_user",
    password: process.env.DB_PASSWORD || "test_perf_pass",
    database: process.env.DB_NAME || "test_performance",
    max: 25,
    min: 5,
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 5000,
  };

  pool = new Pool(config);

  // Test connection
  pool.query("SELECT NOW()").catch((err) => {
    console.error("Failed to connect to database:", err);
    throw err;
  });

  return pool;
}

export function getPool(): Pool {
  if (!pool) {
    return initDB();
  }
  return pool;
}

export async function closeDB(): Promise<void> {
  if (pool) {
    await pool.end();
    pool = null;
  }
}

