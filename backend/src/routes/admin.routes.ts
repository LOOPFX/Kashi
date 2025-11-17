import { Router } from 'express';
import { body } from 'express-validator';
import {
  createTestAccount,
  getTestAccounts,
  getAuditLogs,
  getSystemStats
} from '../controllers/admin.controller';
import { authenticateToken } from '../middleware/auth';

const router = Router();

// All admin routes require authentication
// In production, add additional admin role check middleware
router.use(authenticateToken);

// Create test account
router.post(
  '/test-accounts',
  [
    body('username').trim().isLength({ min: 3, max: 50 }),
    body('phoneNumber').matches(/^\+265\d{9}$/),
    body('testGroup').optional().trim(),
    body('initialBalance').optional().isFloat({ min: 0 })
  ],
  createTestAccount
);

// Get all test accounts
router.get('/test-accounts', getTestAccounts);

// Get audit logs
router.get('/audit-logs', getAuditLogs);

// Get system statistics
router.get('/stats', getSystemStats);

export default router;
