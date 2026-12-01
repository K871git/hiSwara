import { Pool } from "pg";
import dotenv from "dotenv";

dotenv.config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
});

pool.on("connect", () => {
  console.log("connection is establish");
});

pool.on("error", (err) => {
  console.error("connection error :", err.message);
});

export default pool;
