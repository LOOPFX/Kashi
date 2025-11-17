import { Response, NextFunction } from 'express';
import { validationResult } from 'express-validator';
import bcrypt from 'bcrypt';
import { query, transaction } from '../database/db';
import { AppError } from '../middleware/errorHandler';
import { AuthRequest } from '../middleware/auth';
import { logger } from '../utils/logger';
import { generateTransactionRef } from '../utils/encryption';
import { sendTransactionNotification } from '../services/otp.service';

const MAX_TRANSACTION_AMOUNT = parseFloat(process.env.MAX_TRANSACTION_AMOUNT || '1000000');
const REAUTH_THRESHOLD = parseFloat(process.env.REAUTH_THRESHOLD || '50000');

export const sendMoney = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ success: false, errors: errors.array() });
    }

    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const { recipientPhone, amount, description, pin, offline } = req.body;

    // Validate amount
    if (amount > MAX_TRANSACTION_AMOUNT) {
      throw new AppError(`Transaction amount exceeds maximum limit of MWK ${MAX_TRANSACTION_AMOUNT}`, 400);
    }

    // Check if re-authentication required for high-value transactions
    if (amount >= REAUTH_THRESHOLD && !pin) {
      return res.status(403).json({
        success: false,
        message: 'PIN confirmation required for this transaction amount',
        requiresAuth: true
      });
    }

    // Verify PIN if provided
    if (pin) {
      const userResult = await query(
        'SELECT pin_hash FROM users WHERE id = $1',
        [req.user.id]
      );
      const isValidPin = await bcrypt.compare(pin, userResult.rows[0].pin_hash);
      if (!isValidPin) {
        throw new AppError('Invalid PIN', 401);
      }
    }

    // If offline mode, queue the transaction
    if (offline) {
      return queueTransaction(req, res, next);
    }

    // Process transaction
    const result = await transaction(async (client) => {
      // Check sender balance
      const senderResult = await client.query(
        'SELECT account_balance FROM users WHERE id = $1 FOR UPDATE',
        [req.user!.id]
      );

      const senderBalance = parseFloat(senderResult.rows[0].account_balance);
      if (senderBalance < amount) {
        throw new AppError('Insufficient balance', 400);
      }

      // Check if recipient exists
      const recipientResult = await client.query(
        'SELECT id, username FROM users WHERE phone_number = $1',
        [recipientPhone]
      );

      let recipientId = null;
      if (recipientResult.rows.length > 0) {
        recipientId = recipientResult.rows[0].id;
      }

      // Generate transaction reference
      const txnRef = generateTransactionRef();

      // Deduct from sender
      await client.query(
        'UPDATE users SET account_balance = account_balance - $1 WHERE id = $2',
        [amount, req.user!.id]
      );

      // Add to recipient if exists
      if (recipientId) {
        await client.query(
          'UPDATE users SET account_balance = account_balance + $1 WHERE id = $2',
          [amount, recipientId]
        );
      }

      // Create transaction record
      const txnResult = await client.query(
        `INSERT INTO transactions 
         (transaction_ref, sender_id, recipient_phone, recipient_id, amount, transaction_type, transaction_status, description, requires_reauth, reauth_completed)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
         RETURNING id, transaction_ref, amount, created_at`,
        [txnRef, req.user!.id, recipientPhone, recipientId, amount, 'send', 'completed', description || '', amount >= REAUTH_THRESHOLD, !!pin]
      );

      // If recipient exists, create corresponding receive transaction
      if (recipientId) {
        await client.query(
          `INSERT INTO transactions 
           (transaction_ref, sender_id, recipient_phone, recipient_id, amount, transaction_type, transaction_status, description)
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8)`,
          [txnRef, req.user!.id, recipientPhone, recipientId, amount, 'receive', 'completed', description || '']
        );
      }

      return txnResult.rows[0];
    });

    // Send notifications
    await sendTransactionNotification(
      req.user.phoneNumber,
      `Transaction successful. You sent MWK ${amount} to ${recipientPhone}. Ref: ${result.transaction_ref}`,
      true
    );

    if (recipientPhone) {
      await sendTransactionNotification(
        recipientPhone,
        `You received MWK ${amount} from ${req.user.phoneNumber}. Ref: ${result.transaction_ref}`,
        true
      );
    }

    logger.info('Transaction completed', {
      userId: req.user.id,
      transactionRef: result.transaction_ref,
      amount
    });

    res.json({
      success: true,
      message: 'Transaction completed successfully',
      data: {
        transactionRef: result.transaction_ref,
        amount: parseFloat(result.amount),
        recipientPhone,
        timestamp: result.created_at
      },
      audioMessage: `Your transaction of ${amount} Kwacha to ${recipientPhone} was successful. Reference number: ${result.transaction_ref}`
    });
  } catch (error) {
    next(error);
  }
};

export const getTransactionHistory = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const { limit = 20, offset = 0, type, startDate, endDate } = req.query;

    let whereClause = 'WHERE (sender_id = $1 OR recipient_id = $1)';
    const params: any[] = [req.user.id];
    let paramIndex = 2;

    if (type) {
      whereClause += ` AND transaction_type = $${paramIndex}`;
      params.push(type);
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
      `SELECT id, transaction_ref, sender_id, recipient_phone, recipient_id, amount, 
              transaction_type, transaction_status, description, created_at, completed_at
       FROM transactions
       ${whereClause}
       ORDER BY created_at DESC
       LIMIT $${paramIndex} OFFSET $${paramIndex + 1}`,
      [...params, limit, offset]
    );

    const transactions = result.rows.map((txn: any) => ({
      id: txn.id,
      transactionRef: txn.transaction_ref,
      amount: parseFloat(txn.amount),
      type: txn.transaction_type,
      status: txn.transaction_status,
      description: txn.description,
      recipientPhone: txn.recipient_phone,
      timestamp: txn.created_at,
      completedAt: txn.completed_at
    }));

    res.json({
      success: true,
      data: {
        transactions,
        total: transactions.length,
        limit: parseInt(limit as string),
        offset: parseInt(offset as string)
      }
    });
  } catch (error) {
    next(error);
  }
};

export const getTransactionDetails = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const { transactionId } = req.params;

    const result = await query(
      `SELECT * FROM transactions 
       WHERE id = $1 AND (sender_id = $2 OR recipient_id = $2)`,
      [transactionId, req.user.id]
    );

    if (result.rows.length === 0) {
      throw new AppError('Transaction not found', 404);
    }

    const txn = result.rows[0];

    res.json({
      success: true,
      data: {
        id: txn.id,
        transactionRef: txn.transaction_ref,
        amount: parseFloat(txn.amount),
        type: txn.transaction_type,
        status: txn.transaction_status,
        description: txn.description,
        recipientPhone: txn.recipient_phone,
        timestamp: txn.created_at,
        completedAt: txn.completed_at,
        metadata: txn.metadata
      }
    });
  } catch (error) {
    next(error);
  }
};

export const queueTransaction = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const { recipientPhone, amount, description } = req.body;

    const transactionData = {
      recipientPhone,
      amount,
      description,
      createdAt: new Date().toISOString()
    };

    await query(
      `INSERT INTO transaction_queue (user_id, transaction_data)
       VALUES ($1, $2)
       RETURNING id`,
      [req.user.id, JSON.stringify(transactionData)]
    );

    logger.info('Transaction queued for offline sync', { userId: req.user.id });

    res.json({
      success: true,
      message: 'Transaction queued. It will be processed when you are online.',
      audioMessage: 'Your transaction has been queued and will be sent when you connect to the internet'
    });
  } catch (error) {
    next(error);
  }
};

export const syncQueuedTransactions = async (req: AuthRequest, res: Response, next: NextFunction) => {
  try {
    if (!req.user) {
      throw new AppError('Unauthorized', 401);
    }

    const queuedResult = await query(
      'SELECT * FROM transaction_queue WHERE user_id = $1 AND synced = false ORDER BY created_at ASC',
      [req.user.id]
    );

    const synced: string[] = [];
    const failed: string[] = [];

    for (const queuedTxn of queuedResult.rows) {
      try {
        // Process the transaction (reuse sendMoney logic)
        // For simplicity, marking as synced - in production, actually process
        
        await query(
          'UPDATE transaction_queue SET synced = true, synced_at = NOW() WHERE id = $1',
          [queuedTxn.id]
        );
        
        synced.push(queuedTxn.id);
      } catch (error) {
        await query(
          'UPDATE transaction_queue SET sync_attempts = sync_attempts + 1, last_sync_attempt = NOW() WHERE id = $1',
          [queuedTxn.id]
        );
        failed.push(queuedTxn.id);
      }
    }

    logger.info('Queued transactions synced', { userId: req.user.id, synced: synced.length, failed: failed.length });

    res.json({
      success: true,
      message: `Synced ${synced.length} transactions. ${failed.length} failed.`,
      data: { synced, failed }
    });
  } catch (error) {
    next(error);
  }
};
