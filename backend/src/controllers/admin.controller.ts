import { Response, NextFunction } from 'express';
import { validationResult } from 'express-validator';
import bcrypt from 'bcrypt';
import { query, transaction } from '../database/db';
import { AuthRequest } from '../middleware/auth';
import { logger } from '../utils/logger';

const BCRYPT_ROUNDS = parseInt(process.env.BCRYPT_ROUNDS || '10');

export const createTestAccount = async (req: AuthRequest, res: Response, next: NextFunction): Promise<void> => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      res.status(400).json({ success: false, errors: errors.array() });
      return;
    }

    const { username, phoneNumber, testGroup, initialBalance = 10000 } = req.body;

    // Generate default PIN: 123456
    const defaultPin = '123456';
    const pinHash = await bcrypt.hash(defaultPin, BCRYPT_ROUNDS);

    // Generate participant code
    const participantCode = `TEST${Date.now().toString().slice(-6)}`;

    const result = await transaction(async (client) => {
      // Create user
      const userResult = await client.query(
        `INSERT INTO users (username, phone_number, pin_hash, account_balance, phone_verified)
         VALUES ($1, $2, $3, $4, true)
         RETURNING id, username, phone_number, account_balance`,
        [username, phoneNumber, pinHash, initialBalance]
      );

      const user = userResult.rows[0];

      // Create test account record
      const testAccountResult = await client.query(
        `INSERT INTO test_accounts (user_id, test_group, participant_code)
         VALUES ($1, $2, $3)
         RETURNING *`,
        [user.id, testGroup, participantCode]
      );

      return { user, testAccount: testAccountResult.rows[0] };
    });

    logger.info('Test account created', { userId: result.user.id, participantCode });

    res.status(201).json({
      success: true,
      message: 'Test account created successfully',
      data: {
        userId: result.user.id,
        username: result.user.username,
        phoneNumber: result.user.phone_number,
        participantCode,
        defaultPin,
        initialBalance: parseFloat(result.user.account_balance)
      }
    });
  } catch (error) {
    next(error);
  }
};

export const getTestAccounts = async (_req: AuthRequest, res: Response, next: NextFunction): Promise<void> => {
  try {
    const result = await query(
      `SELECT ta.id, ta.participant_code, ta.test_group, ta.consent_given, 
              ta.study_completed, ta.created_at,
              u.username, u.phone_number, u.account_balance, u.created_at as user_created_at
       FROM test_accounts ta
       JOIN users u ON ta.user_id = u.id
       ORDER BY ta.created_at DESC`
    );

    const testAccounts = result.rows.map((row: any) => ({
      id: row.id,
      participantCode: row.participant_code,
      testGroup: row.test_group,
      consentGiven: row.consent_given,
      studyCompleted: row.study_completed,
      username: row.username,
      phoneNumber: row.phone_number,
      accountBalance: parseFloat(row.account_balance),
      createdAt: row.created_at
    }));

    res.json({
      success: true,
      data: {
        testAccounts,
        total: testAccounts.length
      }
    });
  } catch (error) {
    next(error);
  }
};

export const getAuditLogs = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    const { limit = 100, offset = 0, action, startDate, endDate } = req.query;

    let whereClause = 'WHERE 1=1';
    const params: any[] = [];
    let paramIndex = 1;

    if (action) {
      whereClause += ` AND action = $${paramIndex}`;
      params.push(action);
      paramIndex++;
    }

    if (startDate) {
      whereClause += ` AND created_at >= $${paramIndex}`;
      params.push(startDate);
      paramIndex++;
    }

    if (endDate) {
      whereClause += ` AND created_at <= $${paramIndex}`;
      params.push(endDate);
      paramIndex++;
    }

    const result = await query(
      `SELECT id, user_id_hash, action, resource_type, resource_id, 
              status, metadata, created_at
       FROM audit_logs
       ${whereClause}
       ORDER BY created_at DESC
       LIMIT $${paramIndex} OFFSET $${paramIndex + 1}`,
      [...params, limit, offset]
    );

    res.json({
      success: true,
      data: {
        logs: result.rows,
        total: result.rows.length
      }
    });
  } catch (error) {
    next(error);
  }
};

export const getSystemStats = async (_req: AuthRequest, res: Response, next: NextFunction): Promise<void> => {
  try {
    // Get user statistics
    const userStats = await query(
      `SELECT 
        COUNT(*) as total_users,
        COUNT(CASE WHEN phone_verified = true THEN 1 END) as verified_users,
        COUNT(CASE WHEN accessibility_enabled = true THEN 1 END) as accessibility_users
       FROM users`
    );

    // Get transaction statistics
    const txnStats = await query(
      `SELECT 
        COUNT(*) as total_transactions,
        COUNT(CASE WHEN transaction_status = 'completed' THEN 1 END) as completed_transactions,
        COUNT(CASE WHEN transaction_status = 'failed' THEN 1 END) as failed_transactions,
        SUM(CASE WHEN transaction_status = 'completed' THEN amount ELSE 0 END) as total_volume
       FROM transactions`
    );

    // Get test account statistics
    const testStats = await query(
      `SELECT 
        COUNT(*) as total_test_accounts,
        COUNT(CASE WHEN consent_given = true THEN 1 END) as consented_accounts,
        COUNT(CASE WHEN study_completed = true THEN 1 END) as completed_studies
       FROM test_accounts`
    );

    res.json({
      success: true,
      data: {
        users: userStats.rows[0],
        transactions: {
          ...txnStats.rows[0],
          total_volume: parseFloat(txnStats.rows[0].total_volume || 0)
        },
        testAccounts: testStats.rows[0],
        timestamp: new Date().toISOString()
      }
    });
  } catch (error) {
    next(error);
  }
};
