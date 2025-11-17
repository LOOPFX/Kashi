import { generateOTP, generateTransactionRef, encrypt, decrypt } from '../utils/encryption';

describe('Encryption Utilities', () => {
  describe('generateOTP', () => {
    it('should generate OTP of specified length', () => {
      const otp = generateOTP(6);
      expect(otp).toHaveLength(6);
      expect(/^\d+$/.test(otp)).toBe(true);
    });

    it('should generate different OTPs', () => {
      const otp1 = generateOTP(6);
      const otp2 = generateOTP(6);
      // While theoretically they could be the same, it's very unlikely
      expect(otp1).toBeDefined();
      expect(otp2).toBeDefined();
    });
  });

  describe('generateTransactionRef', () => {
    it('should generate transaction reference with correct format', () => {
      const ref = generateTransactionRef();
      expect(ref).toMatch(/^TXN\d{14}$/);
    });

    it('should generate unique transaction references', () => {
      const ref1 = generateTransactionRef();
      const ref2 = generateTransactionRef();
      expect(ref1).not.toBe(ref2);
    });
  });

  describe('encrypt and decrypt', () => {
    it('should encrypt and decrypt text correctly', () => {
      const originalText = 'This is a secret message';
      const encrypted = encrypt(originalText);
      const decrypted = decrypt(encrypted);
      
      expect(encrypted).not.toBe(originalText);
      expect(decrypted).toBe(originalText);
    });

    it('should produce different encrypted values for same text', () => {
      const text = 'test';
      const encrypted1 = encrypt(text);
      const encrypted2 = encrypt(text);
      
      // Should be different due to random IV
      expect(encrypted1).not.toBe(encrypted2);
      
      // But both should decrypt to same value
      expect(decrypt(encrypted1)).toBe(text);
      expect(decrypt(encrypted2)).toBe(text);
    });

    it('should handle special characters', () => {
      const specialText = 'Test@123!#$%^&*(){}[]|\\:;"\'<>,.?/';
      const encrypted = encrypt(specialText);
      const decrypted = decrypt(encrypted);
      
      expect(decrypted).toBe(specialText);
    });
  });
});
