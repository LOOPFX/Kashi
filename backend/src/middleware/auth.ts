import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';
import { AppError } from './errorHandler';
import { query } from '../database/db';
import { logger } from '../utils/logger';

export interface AuthRequest extends Request {
  user?: {
    id: string;
    username: string;
    phoneNumber: string;
  };
  body: any;
  params: any;
  query: any;
}

export const authenticateToken = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1]; // Bearer TOKEN

    if (!token) {
      throw new AppError('Access token required', 401);
    }

    const secret = process.env.JWT_SECRET;
    if (!secret) {
      throw new AppError('JWT secret not configured', 500);
    }

    // Verify token
    const decoded = jwt.verify(token, secret) as any;

    // Check if session is still valid
    const sessionCheck = await query(
      'SELECT * FROM sessions WHERE user_id = $1 AND token_hash = $2 AND revoked = false AND expires_at > NOW()',
      [decoded.userId, token]
    );

    if (sessionCheck.rows.length === 0) {
      throw new AppError('Invalid or expired session', 401);
    }

    // Attach user info to request
    req.user = {
      id: decoded.userId,
      username: decoded.username,
      phoneNumber: decoded.phoneNumber
    };

    next();
  } catch (error) {
    if (error instanceof jwt.JsonWebTokenError) {
      logger.warn('Invalid JWT token', { error: (error as Error).message });
      res.status(401).json({
        success: false,
        message: 'Invalid authentication token'
      });
      return;
    }
    next(error);
  }
};

export const optionalAuth = async (
  req: AuthRequest,
  _res: Response,
  next: NextFunction
): Promise<void> => {
  try {
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1];

    if (token) {
      const secret = process.env.JWT_SECRET;
      if (secret) {
        const decoded = jwt.verify(token, secret) as any;
        req.user = {
          id: decoded.userId,
          username: decoded.username,
          phoneNumber: decoded.phoneNumber
        };
      }
    }
    next();
  } catch (error) {
    // Continue without authentication
    next();
  }
};
