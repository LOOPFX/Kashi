import { Router } from 'express';
import { body } from 'express-validator';
import { 
  register, 
  login, 
  verifyOTP, 
  logout,
  refreshToken 
} from '../controllers/auth.controller';
import { authRateLimiter } from '../middleware/rateLimiter';

const router = Router();

// Registration
router.post(
  '/register',
  authRateLimiter,
  [
    body('username').trim().isLength({ min: 3, max: 50 }).withMessage('Username must be 3-50 characters'),
    body('phoneNumber').matches(/^\+265\d{9}$/).withMessage('Invalid Malawi phone number format (+265XXXXXXXXX)'),
    body('pin').isLength({ min: 4, max: 6 }).isNumeric().withMessage('PIN must be 4-6 digits')
  ],
  register
);

// Login
router.post(
  '/login',
  authRateLimiter,
  [
    body('phoneNumber').matches(/^\+265\d{9}$/).withMessage('Invalid phone number'),
    body('pin').optional().isLength({ min: 4, max: 6 }).withMessage('Invalid PIN'),
    body('biometricToken').optional().isString(),
    body('voiceToken').optional().isString()
  ],
  login
);

// Verify OTP
router.post(
  '/verify-otp',
  authRateLimiter,
  [
    body('phoneNumber').matches(/^\+265\d{9}$/).withMessage('Invalid phone number'),
    body('otp').isLength({ min: 6, max: 6 }).isNumeric().withMessage('OTP must be 6 digits')
  ],
  verifyOTP
);

// Logout
router.post('/logout', logout);

// Refresh token
router.post('/refresh-token', refreshToken);

export default router;
