import { Request, Response, NextFunction } from 'express';
import { validationResult } from 'express-validator';
import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import { query, transaction } from '../database/db';
import { AppError } from '../middleware/errorHandler';
import { logger } from '../utils/logger';
import { encrypt, generateOTP } from '../utils/encryption';
import { sendOTP } from '../services/otp.service';

const BCRYPT_ROUNDS = parseInt(process.env.BCRYPT_ROUNDS || '10');
const JWT_SECRET = process.env.JWT_SECRET || 'secret';

export const register = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      res.status(400).json({ success: false, errors: errors.array() });
      return;
    }

    const { username, phoneNumber, pin, voiceTemplate } = req.body;

    // Check if user already exists
    const existingUser = await query(
      'SELECT id FROM users WHERE username = $1 OR phone_number = $2',
      [username, phoneNumber]
    );

    if (existingUser.rows.length > 0) {
      throw new AppError('Username or phone number already exists', 409);
    }

    // Hash PIN
    const pinHash = await bcrypt.hash(pin, BCRYPT_ROUNDS);

    // Encrypt voice template if provided
    let voiceTemplateEncrypted = null;
    if (voiceTemplate) {
      voiceTemplateEncrypted = encrypt(voiceTemplate);
    }

    // Generate OTP for phone verification
    const otp = generateOTP(6);
    const otpExpiry = new Date(Date.now() + 5 * 60 * 1000); // 5 minutes

    await transaction(async (client) => {
      // Insert user
      const userResult = await client.query(
        `INSERT INTO users (username, phone_number, pin_hash, voice_template_encrypted, voice_auth_enabled)
         VALUES ($1, $2, $3, $4, $5) RETURNING id, username, phone_number`,
        [username, phoneNumber, pinHash, voiceTemplateEncrypted, !!voiceTemplate]
      );

      const user = userResult.rows[0];

      // Store OTP
      await client.query(
        `INSERT INTO otp_verifications (phone_number, otp_code, otp_type, expires_at)
         VALUES ($1, $2, $3, $4)`,
        [phoneNumber, otp, 'registration', otpExpiry]
      );

      // Send OTP via SMS/Voice
      await sendOTP(phoneNumber, otp, 'voice');

      logger.info('User registered successfully', { userId: user.id, username });
    });

    res.status(201).json({
      success: true,
      message: 'Registration successful. Please verify your phone number with the OTP sent.',
      data: { phoneNumber }
    });
  } catch (error) {
    next(error);
  }
};

export const login = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      res.status(400).json({ success: false, errors: errors.array() });
      return;
    }

    const { phoneNumber, pin, biometricToken, voiceToken } = req.body;

    // Fetch user
    const userResult = await query(
      `SELECT id, username, phone_number, pin_hash, phone_verified, account_status, 
              failed_login_attempts, locked_until, voice_auth_enabled, voice_template_encrypted
       FROM users WHERE phone_number = $1`,
      [phoneNumber]
    );

    if (userResult.rows.length === 0) {
      throw new AppError('Invalid credentials', 401);
    }

    const user = userResult.rows[0];

    // Check if account is locked
    if (user.locked_until && new Date(user.locked_until) > new Date()) {
      throw new AppError('Account temporarily locked. Please try again later.', 423);
    }

    // Check if phone is verified
    if (!user.phone_verified) {
      throw new AppError('Phone number not verified. Please complete registration.', 403);
    }

    // Check account status
    if (user.account_status !== 'active') {
      throw new AppError('Account is not active', 403);
    }

    let authenticated = false;

    // Authenticate with PIN
    if (pin) {
      authenticated = await bcrypt.compare(pin, user.pin_hash);
    }
    // Authenticate with biometric (simulated)
    else if (biometricToken) {
      authenticated = true; // In real implementation, verify biometric token
    }
    // Authenticate with voice
    else if (voiceToken && user.voice_auth_enabled) {
      // In real implementation, compare voice token with stored voice template
      authenticated = true;
    }

    if (!authenticated) {
      // Increment failed attempts
      await query(
        `UPDATE users SET failed_login_attempts = failed_login_attempts + 1,
         locked_until = CASE 
           WHEN failed_login_attempts + 1 >= $2 THEN NOW() + INTERVAL '30 minutes'
           ELSE locked_until
         END
         WHERE id = $1`,
        [user.id, parseInt(process.env.MAX_FAILED_LOGIN_ATTEMPTS || '5')]
      );

      throw new AppError('Invalid credentials', 401);
    }

    // Reset failed attempts on successful login
    await query(
      `UPDATE users SET failed_login_attempts = 0, locked_until = NULL, last_login = NOW()
       WHERE id = $1`,
      [user.id]
    );

    // Generate JWT token
    const tokenPayload = { userId: user.id, username: user.username, phoneNumber: user.phone_number };
    const token = jwt.sign(tokenPayload, JWT_SECRET);

    // Store session
    const expiresAt = new Date(Date.now() + 24 * 60 * 60 * 1000); // 24 hours
    await query(
      `INSERT INTO sessions (user_id, token_hash, device_info, ip_address, expires_at)
       VALUES ($1, $2, $3, $4, $5)`,
      [user.id, token, JSON.stringify(req.headers['user-agent']), req.ip, expiresAt]
    );

    logger.info('User logged in successfully', { userId: user.id, username: user.username });

    res.json({
      success: true,
      message: 'Login successful',
      data: {
        token,
        user: {
          id: user.id,
          username: user.username,
          phoneNumber: user.phone_number
        }
      }
    });
  } catch (error) {
    next(error);
  }
};

export const verifyOTP = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      res.status(400).json({ success: false, errors: errors.array() });
      return;
    }

    const { phoneNumber, otp } = req.body;

    // Find OTP record
    const otpResult = await query(
      `SELECT * FROM otp_verifications 
       WHERE phone_number = $1 AND otp_code = $2 AND verified = false 
       AND expires_at > NOW() ORDER BY created_at DESC LIMIT 1`,
      [phoneNumber, otp]
    );

    if (otpResult.rows.length === 0) {
      // Increment attempts
      await query(
        `UPDATE otp_verifications SET attempts = attempts + 1
         WHERE phone_number = $1 AND verified = false`,
        [phoneNumber]
      );
      throw new AppError('Invalid or expired OTP', 400);
    }

    const otpRecord = otpResult.rows[0];

    // Check max attempts
    if (otpRecord.attempts >= parseInt(process.env.OTP_MAX_ATTEMPTS || '3')) {
      throw new AppError('Maximum OTP attempts exceeded', 429);
    }

    // Mark OTP as verified
    await query(
      `UPDATE otp_verifications SET verified = true, verified_at = NOW() WHERE id = $1`,
      [otpRecord.id]
    );

    // Mark user phone as verified
    await query(
      `UPDATE users SET phone_verified = true WHERE phone_number = $1`,
      [phoneNumber]
    );

    logger.info('OTP verified successfully', { phoneNumber });

    res.json({
      success: true,
      message: 'Phone number verified successfully'
    });
  } catch (error) {
    next(error);
  }
};

export const logout = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1];

    if (token) {
      await query(
        `UPDATE sessions SET revoked = true, revoked_at = NOW() WHERE token_hash = $1`,
        [token]
      );
    }

    res.json({
      success: true,
      message: 'Logged out successfully'
    });
  } catch (error) {
    next(error);
  }
};

export const refreshToken = async (_req: Request, res: Response, next: NextFunction): Promise<void> => {
  try {
    // Implementation for refresh token
    res.json({
      success: true,
      message: 'Token refreshed'
    });
  } catch (error) {
    next(error);
  }
};
