# Kashi - Accessible Mobile Digital Wallet

## Overview

Kashi is a secure, accessible mobile wallet prototype designed for visually and physically impaired users in Malawi. The application provides voice-first interaction, comprehensive accessibility features, and secure transaction management.

## Architecture

- **Mobile App**: Flutter (Android/iOS)
- **Backend**: Node.js with TypeScript + Express
- **Database**: PostgreSQL
- **Voice Services**: Google Cloud Speech-to-Text / Text-to-Speech
- **Security**: AES-256 encryption, JWT authentication, biometric auth

## Key Features

- ✅ Voice-first navigation (all features accessible via voice)
- ✅ Multi-factor authentication (biometric, voice, PIN)
- ✅ Check balance, send money, transaction history
- ✅ Accessibility features enabled by default
- ✅ Offline transaction queueing
- ✅ Haptic feedback and high-contrast UI
- ✅ Admin panel for research and testing

## Project Structure

```
Kashi/
├── mobile/              # Flutter mobile application
│   ├── lib/            # Dart source code
│   ├── android/        # Android-specific files
│   ├── ios/            # iOS-specific files
│   └── test/           # Unit and widget tests
├── backend/            # Node.js + TypeScript backend
│   ├── src/           # TypeScript source code
│   ├── dist/          # Compiled JavaScript
│   └── tests/         # Backend tests
├── database/          # Database schemas and migrations
└── docs/             # Additional documentation
```

## Quick Start

### Prerequisites

- Flutter SDK (>=3.0.0)
- Node.js (>=18.x)
- PostgreSQL (>=14.x)
- Android Studio / Xcode (for mobile development)
- Google Cloud account (for STT/TTS services)

### Backend Setup

```bash
cd backend
npm install
cp .env.example .env
# Configure your environment variables
npm run build
npm run migrate
npm run dev
```

### Mobile Setup

```bash
cd mobile
flutter pub get
flutter run
```

### Database Setup

```bash
cd database
psql -U postgres -f schema.sql
```

## Environment Variables

### Backend (.env)

```
NODE_ENV=development
PORT=3000
DATABASE_URL=postgresql://user:password@localhost:5432/kashi
JWT_SECRET=your-jwt-secret-key
ENCRYPTION_KEY=your-32-byte-encryption-key
GOOGLE_CLOUD_PROJECT_ID=your-project-id
GOOGLE_APPLICATION_CREDENTIALS=path/to/credentials.json
```

### Mobile (config)

Configure in `mobile/lib/config/app_config.dart`

## API Documentation

See [API_DOCS.md](./docs/API_DOCS.md) for detailed API endpoint documentation.

## Security Features

- TLS 1.2+ for all communications
- AES-256 encryption for sensitive data
- Bcrypt/Argon2 password hashing
- JWT session management
- Biometric authentication
- Voice biometric verification
- Transaction re-authentication for high-value transfers

## Accessibility Features (Default ON)

- Voice navigation for all features
- Text-to-Speech feedback
- Speech-to-Text input
- Large buttons and high-contrast UI
- Haptic feedback (vibration patterns)
- Customizable accessibility settings

## Testing

```bash
# Backend tests
cd backend
npm test

# Mobile tests
cd mobile
flutter test
```

## Research & Ethics

This is a research prototype. All user data is anonymized for research purposes. See [ETHICS.md](./docs/ETHICS.md) for details on data handling and consent procedures.

## License

[Specify your license here]

## Contributors

Group 10 - MUST Computer Science Department

## Support

For issues or questions, contact: [your-contact-info]

---

Last Updated: November 17, 2025
