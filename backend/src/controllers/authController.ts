import { Request, Response } from "express";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import pool from "../db";

const JWT_SECRET = process.env.JWT_SECRET || "hiswara-secret";

// Register function :
export const register = async (req: Request, res: Response) => {
  const { name, email, password, native_language = "marathi" } = req.body;

  if (!name || !email || !password) {
    res
      .status(400)
      .json({ message: "Name, email and password are required..!" });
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
      `INSERT INTO users (name, email, password, native_language) VALUES($1, $2, $3, $4) RETURNING id, name, email, native_language`,
      [name, email, password, native_language],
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
export const login = (req: Request, res: Response) => {
    const {email, password}=req.body;

    if(!email || !password){
        
    }
};
