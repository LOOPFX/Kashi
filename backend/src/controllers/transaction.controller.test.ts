import { Response, NextFunction } from 'express';
import { sendMoney, getTransactionHistory } from './transaction.controller';
import * as db from '../database/db';
import bcrypt from 'bcrypt';
import { AuthRequest } from '../middleware/auth';

// Mock dependencies
jest.mock('../database/db');
jest.mock('bcrypt');

describe('Transaction Controller', () => {
  let mockRequest: Partial<AuthRequest>;
  let mockResponse: Partial<Response>;
  let mockNext: jest.Mock<NextFunction>;

  beforeEach(() => {
    mockRequest = {
      body: {},
      params: {},
      query: {},
      user: {
        id: 'user-123',
        username: 'testuser',
        phoneNumber: '+265991234567'
      }
    };
    mockResponse = {
      status: jest.fn().mockReturnThis(),
      json: jest.fn().mockReturnThis()
    };
    mockNext = jest.fn();
    jest.clearAllMocks();
  });

  describe('sendMoney', () => {
    it('should send money successfully for amounts below threshold', async () => {
      mockRequest.body = {
        recipientPhone: '+265991234568',
        amount: 5000, // Below 50000 threshold
        description: 'Test transfer'
      };

      const mockSenderAccount = {
        id: 'account-1',
        balance: '10000',
        user_id: 'user-123'
      };

      const mockRecipientUser = {
        id: 'user-456'
      };

      const mockRecipientAccount = {
        id: 'account-2'
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn()
            .mockResolvedValueOnce({ rows: [mockSenderAccount] }) // Get sender account
            .mockResolvedValueOnce({ rows: [mockRecipientUser] }) // Get recipient user
            .mockResolvedValueOnce({ rows: [mockRecipientAccount] }) // Get recipient account
            .mockResolvedValueOnce({ rows: [{ id: 'txn-1' }] }) // Insert debit
            .mockResolvedValueOnce({ rows: [{ id: 'txn-2' }] }) // Insert credit
            .mockResolvedValueOnce({ rows: [] }) // Update sender balance
            .mockResolvedValueOnce({ rows: [] }) // Update recipient balance
            .mockResolvedValueOnce({ rows: [] }) // Insert audit log
        };
        return callback(mockClient);
      });

      await sendMoney(mockRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(200);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          message: expect.stringContaining('successful')
        })
      );
    });

    it('should require PIN for amounts above threshold', async () => {
      mockRequest.body = {
        recipientPhone: '+265991234568',
        amount: 60000, // Above 50000 threshold
        description: 'Large transfer',
        pin: '1234'
      };

      const mockSenderAccount = {
        id: 'account-1',
        balance: '100000',
        user_id: 'user-123'
      };

      const mockUserWithPin = {
        pin_hash: 'hashed_pin'
      };

      const mockRecipientUser = {
        id: 'user-456'
      };

      const mockRecipientAccount = {
        id: 'account-2'
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn()
            .mockResolvedValueOnce({ rows: [mockSenderAccount] }) // Get sender account
            .mockResolvedValueOnce({ rows: [mockUserWithPin] }) // Get user for PIN check
            .mockResolvedValueOnce({ rows: [mockRecipientUser] }) // Get recipient user
            .mockResolvedValueOnce({ rows: [mockRecipientAccount] }) // Get recipient account
            .mockResolvedValueOnce({ rows: [{ id: 'txn-1' }] }) // Insert debit
            .mockResolvedValueOnce({ rows: [{ id: 'txn-2' }] }) // Insert credit
            .mockResolvedValueOnce({ rows: [] }) // Update sender balance
            .mockResolvedValueOnce({ rows: [] }) // Update recipient balance
            .mockResolvedValueOnce({ rows: [] }) // Insert audit log
        };
        return callback(mockClient);
      });

      (bcrypt.compare as jest.Mock).mockResolvedValue(true);

      await sendMoney(mockRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(200);
      expect(bcrypt.compare).toHaveBeenCalled();
    });

    it('should return error for insufficient balance', async () => {
      mockRequest.body = {
        recipientPhone: '+265991234568',
        amount: 50000,
        description: 'Test transfer'
      };

      const mockSenderAccount = {
        id: 'account-1',
        balance: '1000', // Insufficient
        user_id: 'user-123'
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn().mockResolvedValueOnce({ rows: [mockSenderAccount] })
        };
        return callback(mockClient);
      });

      await sendMoney(mockRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('Insufficient balance')
        })
      );
    });

    it('should return error if recipient not found', async () => {
      mockRequest.body = {
        recipientPhone: '+265999999999',
        amount: 5000,
        description: 'Test transfer'
      };

      const mockSenderAccount = {
        id: 'account-1',
        balance: '10000',
        user_id: 'user-123'
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn()
            .mockResolvedValueOnce({ rows: [mockSenderAccount] }) // Get sender account
            .mockResolvedValueOnce({ rows: [] }) // Recipient not found
        };
        return callback(mockClient);
      });

      await sendMoney(mockRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(404);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('Recipient not found')
        })
      );
    });

    it('should return error if PIN is wrong for large amounts', async () => {
      mockRequest.body = {
        recipientPhone: '+265991234568',
        amount: 60000,
        description: 'Large transfer',
        pin: 'wrong_pin'
      };

      const mockSenderAccount = {
        id: 'account-1',
        balance: '100000',
        user_id: 'user-123'
      };

      const mockUserWithPin = {
        pin_hash: 'hashed_pin'
      };

      (db.transaction as jest.Mock).mockImplementation(async (callback: Function) => {
        const mockClient = {
          query: jest.fn()
            .mockResolvedValueOnce({ rows: [mockSenderAccount] }) // Get sender account
            .mockResolvedValueOnce({ rows: [mockUserWithPin] }) // Get user for PIN check
        };
        return callback(mockClient);
      });

      (bcrypt.compare as jest.Mock).mockResolvedValue(false);

      await sendMoney(mockRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(401);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          message: expect.stringContaining('Invalid PIN')
        })
      );
    });
  });

  describe('getTransactionHistory', () => {
    it('should retrieve transaction history successfully', async () => {
      mockRequest.query = {
        page: '1',
        limit: '10'
      };

      const mockAccount = {
        id: 'account-1'
      };

      const mockTransactions = [
        {
          id: 'txn-1',
          transaction_reference: 'TXN123',
          amount: '5000',
          transaction_type: 'debit',
          status: 'completed',
          description: 'Test transfer',
          created_at: new Date(),
          recipient_account_id: 'account-2',
          sender_account_id: 'account-1'
        },
        {
          id: 'txn-2',
          transaction_reference: 'TXN124',
          amount: '3000',
          transaction_type: 'credit',
          status: 'completed',
          description: 'Received',
          created_at: new Date(),
          recipient_account_id: 'account-1',
          sender_account_id: 'account-3'
        }
      ];

      const mockCountResult = { rows: [{ count: '2' }] };

      (db.query as jest.Mock)
        .mockResolvedValueOnce({ rows: [mockAccount] }) // Get user account
        .mockResolvedValueOnce({ rows: mockTransactions }) // Get transactions
        .mockResolvedValueOnce(mockCountResult); // Get total count

      await getTransactionHistory(mockRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(200);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          data: expect.objectContaining({
            transactions: expect.any(Array),
            pagination: expect.objectContaining({
              page: 1,
              limit: 10,
              total: 2
            })
          })
        })
      );
    });

    it('should handle empty transaction history', async () => {
      mockRequest.query = {
        page: '1',
        limit: '10'
      };

      const mockAccount = {
        id: 'account-1'
      };

      (db.query as jest.Mock)
        .mockResolvedValueOnce({ rows: [mockAccount] }) // Get user account
        .mockResolvedValueOnce({ rows: [] }) // No transactions
        .mockResolvedValueOnce({ rows: [{ count: '0' }] }); // Zero count

      await getTransactionHistory(mockRequest as AuthRequest, mockResponse as Response, mockNext);

      expect(mockResponse.status).toHaveBeenCalledWith(200);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          data: expect.objectContaining({
            transactions: [],
            pagination: expect.objectContaining({
              total: 0
            })
          })
        })
      );
    });
  });
});
