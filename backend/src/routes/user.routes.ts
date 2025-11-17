import { Router } from 'express';
import { body } from 'express-validator';
import {
  getBalance,
  updateAccessibilitySettings,
  getAccessibilitySettings,
  getUserProfile
} from '../controllers/user.controller';
import { authenticateToken } from '../middleware/auth';

const router = Router();

// All routes require authentication
router.use(authenticateToken);

// Get user profile
router.get('/profile', getUserProfile);

// Get balance
router.get('/balance', getBalance);

// Get accessibility settings
router.get('/accessibility', getAccessibilitySettings);

// Update accessibility settings
router.put(
  '/accessibility',
  [
    body('tts_speed').optional().isFloat({ min: 0.5, max: 2.0 }),
    body('tts_volume').optional().isFloat({ min: 0.0, max: 1.0 }),
    body('haptic_intensity').optional().isFloat({ min: 0.0, max: 1.0 }),
    body('high_contrast').optional().isBoolean(),
    body('large_text').optional().isBoolean()
  ],
  updateAccessibilitySettings
);

export default router;
