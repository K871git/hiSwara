// Main server entry point
import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import pool from "./db";

import authRoutes from "../src/routes/auth";

dotenv.config();

const app = express();

const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

// Health check route
app.get("/health", async (req, res) => {
  try {
    await pool.query("SELECT 1");
    res.json({
      status: "hiSwara is running smoothly",
      database: "connected..!",
    });
  } catch (err) {
    res.status(500).json({
      status: "hiSwara running",
      database: "not connected..!",
    });
  }
});

app.listen(PORT, () => {
  console.log(`hiSwara backend is running on http://localhost:${PORT}`);
});

app.use("/auth", authRoutes);
