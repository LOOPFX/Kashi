import { logger } from '../utils/logger';

// Mock OTP service - In production, integrate with SMS/Voice provider (e.g., Twilio, AfricasTalking)
export const sendOTP = async (
  phoneNumber: string,
  otp: string,
  method: 'sms' | 'voice' = 'sms'
): Promise<boolean> => {
  try {
    if (method === 'voice') {
      // Simulate voice call with TTS
      logger.info(`[MOCK] Voice call to ${phoneNumber}: Your verification code is ${otp.split('').join(' ')}`);
    } else {
      // Simulate SMS
      logger.info(`[MOCK] SMS to ${phoneNumber}: Your Kashi verification code is: ${otp}`);
    }

    // In production, make actual API call:
    // await twilioClient.messages.create({
    //   to: phoneNumber,
    //   from: process.env.TWILIO_PHONE_NUMBER,
    //   body: `Your Kashi verification code is: ${otp}`
    // });

    return true;
  } catch (error) {
    logger.error('Failed to send OTP', { phoneNumber, error });
    return false;
  }
};

export const sendTransactionNotification = async (
  phoneNumber: string,
  message: string,
  useVoice: boolean = false
): Promise<boolean> => {
  try {
    if (useVoice) {
      logger.info(`[MOCK] Voice notification to ${phoneNumber}: ${message}`);
    } else {
      logger.info(`[MOCK] SMS notification to ${phoneNumber}: ${message}`);
    }
    return true;
  } catch (error) {
    logger.error('Failed to send transaction notification', { phoneNumber, error });
    return false;
  }
};
