import { Request, Response, NextFunction } from 'express';
import { register, login, verifyOTP, logout } from './auth.controller';
import * as db from '../database/db';
import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import { sendOTP } from '../services/otp.service';
import { AuthRequest } from '../middleware/auth';

// Mock dependencies
jest.mock('../database/db');
jest.mock('../services/otp.service');
jest.mock('bcrypt');
jest.mock('jsonwebtoken');

describe('Auth Controller', () => {
  let mockRequest: Partial<Request | AuthRequest>;
  let mockResponse: Partial<Response>;
  let mockNext: jest.Mock<NextFunction>;

  beforeEach(() => {
    mockRequest = {
      body: {},
      params: {},
      query: {}
    };
    mockResponse = {
      status: jest.fn().mockReturnThis(),
      json: jest.fn().mockReturnThis()
    };
    mockNext = jest.fn();
    jest.clearAllMocks();
  });

  describe('register', () => {
    it('should register a new user successfully', async () => {
      const userData = {
        username: 'testuser',
        phoneNumber: '+265991234567',
        pin: '1234',
        voiceTemplate: 'base64encodedvoicedata'
      };

      mockRequest.body = userData;

      // Mock database responses
      (db.query as jest.Mock)
        .mockResolvedValueOnce({ rows: [] }) // Check existing user
        .mockResolvedValueOnce({ rows: [{ id: 'user-123' }] }) // Insert user
        .mockResolvedValueOnce({ rows: [] }); // Insert account

      (bcrypt.hash as jest.Mock).mockResolvedValue('hashed_pin');
      (sendOTP as jest.Mock).mockResolvedValue(undefined);

      await register(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(201);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          message: expect.stringContaining('registered successfully')
        })
      );
      expect(sendOTP).toHaveBeenCalledWith('+265991234567');
    });

    it('should return error if user already exists', async () => {
      mockRequest.body = {
        username: 'existinguser',
        phoneNumber: '+265991234567',
        pin: '1234'
      };

      (db.query as jest.Mock).mockResolvedValueOnce({ 
        rows: [{ id: 'existing-user' }] 
      });

      await register(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('already exists')
        })
      );
    });

    it('should handle database errors', async () => {
      mockRequest.body = {
        username: 'testuser',
        phoneNumber: '+265991234567',
        pin: '1234'
      };

      (db.query as jest.Mock).mockRejectedValue(new Error('Database error'));

      await register(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockNext).toHaveBeenCalledWith(expect.any(Error));
    });
  });

  describe('login', () => {
    it('should login user with valid credentials', async () => {
      mockRequest.body = {
        phoneNumber: '+265991234567',
        pin: '1234'
      };

      const mockUser = {
        id: 'user-123',
        username: 'testuser',
        phone_number: '+265991234567',
        pin_hash: 'hashed_pin',
        biometric_enabled: true,
        voice_auth_enabled: false
      };

      (db.query as jest.Mock).mockResolvedValueOnce({ rows: [mockUser] });
      (bcrypt.compare as jest.Mock).mockResolvedValue(true);
      (jwt.sign as jest.Mock).mockReturnValue('mock_jwt_token');

      await login(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(200);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          message: expect.stringContaining('Login successful'),
          data: expect.objectContaining({
            token: 'mock_jwt_token'
          })
        })
      );
    });

    it('should return error for invalid credentials', async () => {
      mockRequest.body = {
        phoneNumber: '+265991234567',
        pin: '1234'
      };

      (db.query as jest.Mock).mockResolvedValueOnce({ rows: [] });

      await login(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(401);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('Invalid credentials')
        })
      );
    });

    it('should return error for wrong PIN', async () => {
      mockRequest.body = {
        phoneNumber: '+265991234567',
        pin: 'wrong_pin'
      };

      const mockUser = {
        id: 'user-123',
        username: 'testuser',
        phone_number: '+265991234567',
        pin_hash: 'hashed_pin'
      };

      (db.query as jest.Mock).mockResolvedValueOnce({ rows: [mockUser] });
      (bcrypt.compare as jest.Mock).mockResolvedValue(false);

      await login(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(401);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('Invalid credentials')
        })
      );
    });
  });

  describe('verifyOTP', () => {
    it('should verify OTP successfully', async () => {
      mockRequest.body = {
        phoneNumber: '+265991234567',
        otp: '123456'
      };

      const futureTime = new Date(Date.now() + 10 * 60 * 1000);
      const mockOTP = {
        code: '123456',
        expires_at: futureTime,
        attempts: 0
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn()
            .mockResolvedValueOnce({ rows: [mockOTP] }) // Get OTP
            .mockResolvedValueOnce({ rows: [] }) // Delete OTP
            .mockResolvedValueOnce({ rows: [] }) // Update user verification
        };
        return callback(mockClient);
      });

      await verifyOTP(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(200);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          message: expect.stringContaining('verified successfully')
        })
      );
    });

    it('should return error for expired OTP', async () => {
      mockRequest.body = {
        phoneNumber: '+265991234567',
        otp: '123456'
      };

      const pastTime = new Date(Date.now() - 10 * 60 * 1000);
      const mockOTP = {
        code: '123456',
        expires_at: pastTime,
        attempts: 0
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn().mockResolvedValueOnce({ rows: [mockOTP] })
        };
        return callback(mockClient);
      });

      await verifyOTP(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('expired')
        })
      );
    });

    it('should return error for too many attempts', async () => {
      mockRequest.body = {
        phoneNumber: '+265991234567',
        otp: '123456'
      };

      const futureTime = new Date(Date.now() + 10 * 60 * 1000);
      const mockOTP = {
        code: '123456',
        expires_at: futureTime,
        attempts: 3
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn().mockResolvedValueOnce({ rows: [mockOTP] })
        };
        return callback(mockClient);
      });

      await verifyOTP(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('Too many')
        })
      );
    });

    it('should return error for invalid OTP', async () => {
      mockRequest.body = {
        phoneNumber: '+265991234567',
        otp: 'wrong_otp'
      };

      const futureTime = new Date(Date.now() + 10 * 60 * 1000);
      const mockOTP = {
        code: '123456',
        expires_at: futureTime,
        attempts: 0
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn()
            .mockResolvedValueOnce({ rows: [mockOTP] }) // Get OTP
            .mockResolvedValueOnce({ rows: [] }) // Update attempts
        };
        return callback(mockClient);
      });

      await verifyOTP(mockRequest as Request, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('Invalid OTP')
        })
      );
    });
  });

  describe('logout', () => {
    it('should logout user successfully', async () => {
      const authRequest = mockRequest as AuthRequest;
      authRequest.user = {
        id: 'user-123',
        username: 'testuser',
        phoneNumber: '+265991234567'
      };

      (db.query as jest.Mock).mockResolvedValue({ rows: [] });

      await logout(authRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(200);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          message: expect.stringContaining('Logged out')
        })
      );
    });

    it('should handle logout without authenticated user', async () => {
      const authRequest = mockRequest as AuthRequest;
      authRequest.user = undefined;

      await logout(authRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(200);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          message: expect.stringContaining('Logged out')
        })
      );
    });
  });
});
