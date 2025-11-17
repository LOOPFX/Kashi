import { Response, NextFunction } from 'express';
import { validationResult } from 'express-validator';
import { query } from '../database/db';
import { AppError } from '../middleware/errorHandler';
import { AuthRequest } from '../middleware/auth';
import { logger } from '../utils/logger';

export const getUserProfile = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const result = await query(
      `SELECT id, username, phone_number, phone_verified, account_balance, 
              account_status, biometric_enabled, voice_auth_enabled, 
              accessibility_enabled, created_at, last_login
       FROM users WHERE id = $1`,
      [req.user.id]
    );

    if (result.rows.length === 0) {
      throw new AppError('User not found', 404);
    }

    const user = result.rows[0];

    res.json({
      success: true,
      data: {
        id: user.id,
        username: user.username,
        phoneNumber: user.phone_number,
        phoneVerified: user.phone_verified,
        accountBalance: parseFloat(user.account_balance),
        accountStatus: user.account_status,
        biometricEnabled: user.biometric_enabled,
        voiceAuthEnabled: user.voice_auth_enabled,
        accessibilityEnabled: user.accessibility_enabled,
        createdAt: user.created_at,
        lastLogin: user.last_login
      }
    });
  } catch (error) {
    next(error);
  }
};

export const getBalance = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const result = await query(
      'SELECT account_balance FROM users WHERE id = $1',
      [req.user.id]
    );

    if (result.rows.length === 0) {
      throw new AppError('User not found', 404);
    }

    const balance = parseFloat(result.rows[0].account_balance);

    logger.info('Balance checked', { userId: req.user.id, balance });

    res.json({
      success: true,
      data: {
        balance,
        currency: 'MWK',
        formatted: `MWK ${balance.toFixed(2)}`
      },
      // Audio-friendly message for TTS
      audioMessage: `Your current balance is ${balance.toFixed(0)} Kwacha`
    });
  } catch (error) {
    next(error);
  }
};

export const getAccessibilitySettings = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const result = await query(
      'SELECT accessibility_enabled, accessibility_settings FROM users WHERE id = $1',
      [req.user.id]
    );

    if (result.rows.length === 0) {
      throw new AppError('User not found', 404);
    }

    const { accessibility_enabled, accessibility_settings } = result.rows[0];

    res.json({
      success: true,
      data: {
        enabled: accessibility_enabled,
        settings: accessibility_settings
      }
    });
  } catch (error) {
    next(error);
  }
};

export const updateAccessibilitySettings = async (req: AuthRequest, res: Response, next: NextFunction): Promise<void> => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      res.status(400).json({ success: false, errors: errors.array() });
      return;
    }

    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const { enabled, tts_speed, tts_volume, haptic_intensity, high_contrast, large_text } = req.body;

    // Build settings object
    const settings: any = {};
    if (tts_speed !== undefined) settings.tts_speed = tts_speed;
    if (tts_volume !== undefined) settings.tts_volume = tts_volume;
    if (haptic_intensity !== undefined) settings.haptic_intensity = haptic_intensity;
    if (high_contrast !== undefined) settings.high_contrast = high_contrast;
    if (large_text !== undefined) settings.large_text = large_text;

    // Update database
    let updateQuery = 'UPDATE users SET';
    const params: any[] = [];
    let paramIndex = 1;

    if (enabled !== undefined) {
      updateQuery += ` accessibility_enabled = $${paramIndex},`;
      params.push(enabled);
      paramIndex++;
    }

    if (Object.keys(settings).length > 0) {
      updateQuery += ` accessibility_settings = accessibility_settings || $${paramIndex}::jsonb,`;
      params.push(JSON.stringify(settings));
      paramIndex++;
    }

    updateQuery = updateQuery.slice(0, -1); // Remove trailing comma
    updateQuery += ` WHERE id = $${paramIndex} RETURNING accessibility_enabled, accessibility_settings`;
    params.push(req.user.id);

    const result = await query(updateQuery, params);

    logger.info('Accessibility settings updated', { userId: req.user.id, settings });

    res.json({
      success: true,
      message: 'Accessibility settings updated',
      data: {
        enabled: result.rows[0].accessibility_enabled,
        settings: result.rows[0].accessibility_settings
      }
    });
  } catch (error) {
    next(error);
  }
};
