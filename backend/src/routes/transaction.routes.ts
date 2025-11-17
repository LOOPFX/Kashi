import { Router } from 'express';
import { body } from 'express-validator';
import {
  sendMoney,
  getTransactionHistory,
  getTransactionDetails,
  queueTransaction,
  syncQueuedTransactions
} from '../controllers/transaction.controller';
import { authenticateToken } from '../middleware/auth';
import { transactionRateLimiter } from '../middleware/rateLimiter';

const router = Router();

// All routes require authentication
router.use(authenticateToken);

// Send money
router.post(
  '/send',
  transactionRateLimiter,
  [
    body('recipientPhone').matches(/^\+265\d{9}$/).withMessage('Invalid recipient phone number'),
    body('amount').isFloat({ min: 1 }).withMessage('Amount must be greater than 0'),
    body('description').optional().trim().isLength({ max: 200 }),
    body('pin').optional().isLength({ min: 4, max: 6 }),
    body('offline').optional().isBoolean()
  ],
  sendMoney
);

// Get transaction history
router.get('/history', getTransactionHistory);

// Get specific transaction details
router.get('/:transactionId', getTransactionDetails);

// Queue transaction for offline mode
router.post('/queue', queueTransaction);

// Sync queued transactions
router.post('/sync', syncQueuedTransactions);

export default router;
