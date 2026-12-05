import { Request, Response } from "express";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import pool from "../db";
import { json } from "node:stream/consumers";

const JWT_SECRET = process.env.JWT_SECRET || "hiswara-secret";

// Register function :
export const register = async (req: Request, res: Response) => {
  const { name, email, password, native_language = "marathi" } = req.body;

  if (!name || !email || !password) {
    res
      .status(400)
      .json({ message: "Name, email and password are required..!" });
    return;
  }

  try {
    const existing = await pool.query("SELECT id FROM users WHERE email = $1", [
      email,
    ]);

    if (existing.rows.length > 0) {
      res.status(409).json({ message: "Email already registred" });
      return;
    }
    const password_hash = await bcrypt.hash(password, 10);

    const result = await pool.query(
      `INSERT INTO users (name, email, password_hash, native_language) VALUES($1, $2, $3, $4) RETURNING id, name, email, native_language`,
      [name, email, password_hash, native_language],
    );

    const user = result.rows[0];
    const token = jwt.sign({ userId: user.id, email: user.email }, JWT_SECRET, {
      expiresIn: "7d",
    });

    res.status(201).json({ token, user });
  } catch (error) {
    console.error("Register error: ", error);
    res.status(500).json({ message: "Server error" });
  }
};

// login method
export const login = async (req: Request, res: Response) => {
  const { email, password } = req.body;

  if (!email || !password) {
    res.status(401).json({ message: "Email or Password required..!" });
    return;
  }

  // implement with try and catch
  try {
    const result = await pool.query(`SELECT * from users where email=$1`, [
      email,
    ]);

    if (result.rows.length === 0) {
      res.status(401).json({ message: "Invalid email or password..!" });
      return;
    }

    const user = result.rows[0];

    const valid = await bcrypt.compare(password, user.password_hash);

    if (!valid) {
      res.status(401).json({ message: "Invalid email or password" });
      return;
    }

    const token = jwt.sign({ userId: user.id, email: user.email }, JWT_SECRET, {
      expiresIn: "7d",
    });

    res.json({
      token,
      user: { id: user.id, email: user.email, name: user.name },
    });
  } catch (err) {
    console.log("Server Error :", err);
    res.status(500).json({ message: "Server error..!" });
  }
};
