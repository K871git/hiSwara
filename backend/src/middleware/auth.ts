import { Request, Response, NextFunction } from "express";
import jwt from "jsonwebtoken";

const JWT_SECRET = process.env.JWT_SECRET || "hiswara-secret";
console.log(JWT_SECRET);

export interface AuthRequest extends Request {
  userId?: number;
  userEmail?: string;
}

export const authenticate = (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return res.status(401).json({ message: "No token provided..!" });
  }

  const token = authHeader?.split(" ")[1] as string;

  try {
    const decoded = jwt.verify(token, JWT_SECRET) as unknown as {
      userId: number;
      email: string;
    };
    req.userId = decoded.userId;
    req.userEmail = decoded.email;
    next();
  } catch (error) {
    console.log("Invalid or expired token. ", error);
    return res.status(500).json("Invalid or expired token.");
  }
};
