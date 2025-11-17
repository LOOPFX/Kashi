# Kashi API Documentation

## Base URL

```
http://localhost:3000/api
```

## Authentication

Most endpoints require a JWT token in the Authorization header:

```
Authorization: Bearer <token>
```

---

## Authentication Endpoints

### POST /auth/register

Register a new user account.

**Request Body:**

```json
{
  "username": "string (3-50 chars)",
  "phoneNumber": "string (+265XXXXXXXXX format)",
  "pin": "string (4-6 digits)",
  "voiceTemplate": "string (optional)"
}
```

**Response:**

```json
{
  "success": true,
  "message": "Registration successful. Please verify your phone number with the OTP sent.",
  "data": {
    "phoneNumber": "+265991234567"
  }
}
```

---

### POST /auth/login

Authenticate user with PIN, biometric, or voice.

**Request Body:**

```json
{
  "phoneNumber": "string (+265XXXXXXXXX)",
  "pin": "string (optional)",
  "biometricToken": "string (optional)",
  "voiceToken": "string (optional)"
}
```

**Response:**

```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "token": "jwt_token_here",
    "user": {
      "id": "uuid",
      "username": "string",
      "phoneNumber": "string"
    }
  }
}
```

---

### POST /auth/verify-otp

Verify phone number with OTP.

**Request Body:**

```json
{
  "phoneNumber": "string",
  "otp": "string (6 digits)"
}
```

**Response:**

```json
{
  "success": true,
  "message": "Phone number verified successfully"
}
```

---

### POST /auth/logout

Logout and revoke session.

**Headers:** `Authorization: Bearer <token>`

**Response:**

```json
{
  "success": true,
  "message": "Logged out successfully"
}
```

---

## User Endpoints

### GET /user/profile

Get user profile information.

**Headers:** `Authorization: Bearer <token>`

**Response:**

```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "username": "string",
    "phoneNumber": "string",
    "phoneVerified": true,
    "accountBalance": 50000.0,
    "accountStatus": "active",
    "biometricEnabled": false,
    "voiceAuthEnabled": true,
    "accessibilityEnabled": true,
    "createdAt": "2025-11-17T10:00:00Z",
    "lastLogin": "2025-11-17T12:00:00Z"
  }
}
```

---

### GET /user/balance

Get current account balance.

**Headers:** `Authorization: Bearer <token>`

**Response:**

```json
{
  "success": true,
  "data": {
    "balance": 50000.0,
    "currency": "MWK",
    "formatted": "MWK 50000.00"
  },
  "audioMessage": "Your current balance is 50000 Kwacha"
}
```

---

### GET /user/accessibility

Get accessibility settings.

**Headers:** `Authorization: Bearer <token>`

**Response:**

```json
{
  "success": true,
  "data": {
    "enabled": true,
    "settings": {
      "tts_speed": 1.0,
      "tts_volume": 1.0,
      "haptic_intensity": 0.8,
      "high_contrast": true,
      "large_text": true
    }
  }
}
```

---

### PUT /user/accessibility

Update accessibility settings.

**Headers:** `Authorization: Bearer <token>`

**Request Body:**

```json
{
  "enabled": true,
  "tts_speed": 1.2,
  "tts_volume": 0.9,
  "haptic_intensity": 0.7,
  "high_contrast": true,
  "large_text": true
}
```

**Response:**

```json
{
  "success": true,
  "message": "Accessibility settings updated",
  "data": {
    "enabled": true,
    "settings": {
      /* updated settings */
    }
  }
}
```

---

## Transaction Endpoints

### POST /transactions/send

Send money to another user.

**Headers:** `Authorization: Bearer <token>`

**Request Body:**

```json
{
  "recipientPhone": "string (+265XXXXXXXXX)",
  "amount": 5000.0,
  "description": "string (optional, max 200 chars)",
  "pin": "string (required for amounts >= 50000)",
  "offline": false
}
```

**Response:**

```json
{
  "success": true,
  "message": "Transaction completed successfully",
  "data": {
    "transactionRef": "TXN20251117123456",
    "amount": 5000.0,
    "recipientPhone": "+265992345678",
    "timestamp": "2025-11-17T12:34:56Z"
  },
  "audioMessage": "Your transaction of 5000 Kwacha to +265992345678 was successful. Reference number: TXN20251117123456"
}
```

**Error Response (Re-auth required):**

```json
{
  "success": false,
  "message": "PIN confirmation required for this transaction amount",
  "requiresAuth": true
}
```

---

### GET /transactions/history

Get transaction history.

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**

- `limit` (optional, default: 20): Number of transactions to return
- `offset` (optional, default: 0): Pagination offset
- `type` (optional): Filter by type (send, receive)
- `startDate` (optional): ISO date string
- `endDate` (optional): ISO date string

**Response:**

```json
{
  "success": true,
  "data": {
    "transactions": [
      {
        "id": "uuid",
        "transactionRef": "TXN20251117123456",
        "amount": 5000.0,
        "type": "send",
        "status": "completed",
        "description": "Payment",
        "recipientPhone": "+265992345678",
        "timestamp": "2025-11-17T12:34:56Z",
        "completedAt": "2025-11-17T12:34:57Z"
      }
    ],
    "total": 15,
    "limit": 20,
    "offset": 0
  }
}
```

---

### GET /transactions/:transactionId

Get specific transaction details.

**Headers:** `Authorization: Bearer <token>`

**Response:**

```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "transactionRef": "TXN20251117123456",
    "amount": 5000.0,
    "type": "send",
    "status": "completed",
    "description": "Payment",
    "recipientPhone": "+265992345678",
    "timestamp": "2025-11-17T12:34:56Z",
    "completedAt": "2025-11-17T12:34:57Z",
    "metadata": {}
  }
}
```

---

### POST /transactions/queue

Queue transaction for offline sync.

**Headers:** `Authorization: Bearer <token>`

**Request Body:**

```json
{
  "recipientPhone": "string",
  "amount": 5000.0,
  "description": "string (optional)"
}
```

**Response:**

```json
{
  "success": true,
  "message": "Transaction queued. It will be processed when you are online.",
  "audioMessage": "Your transaction has been queued and will be sent when you connect to the internet"
}
```

---

### POST /transactions/sync

Sync queued offline transactions.

**Headers:** `Authorization: Bearer <token>`

**Response:**

```json
{
  "success": true,
  "message": "Synced 3 transactions. 0 failed.",
  "data": {
    "synced": ["uuid1", "uuid2", "uuid3"],
    "failed": []
  }
}
```

---

## Admin Endpoints

### POST /admin/test-accounts

Create a test account for research.

**Headers:** `Authorization: Bearer <token>`

**Request Body:**

```json
{
  "username": "string",
  "phoneNumber": "string (+265XXXXXXXXX)",
  "testGroup": "string (optional)",
  "initialBalance": 10000.0
}
```

**Response:**

```json
{
  "success": true,
  "message": "Test account created successfully",
  "data": {
    "userId": "uuid",
    "username": "testuser1",
    "phoneNumber": "+265991234567",
    "participantCode": "TEST123456",
    "defaultPin": "123456",
    "initialBalance": 10000.0
  }
}
```

---

### GET /admin/test-accounts

Get all test accounts.

**Headers:** `Authorization: Bearer <token>`

**Response:**

```json
{
  "success": true,
  "data": {
    "testAccounts": [
      {
        "id": "uuid",
        "participantCode": "TEST123456",
        "testGroup": "control",
        "consentGiven": true,
        "studyCompleted": false,
        "username": "testuser1",
        "phoneNumber": "+265991234567",
        "accountBalance": 10000.0,
        "createdAt": "2025-11-17T10:00:00Z"
      }
    ],
    "total": 10
  }
}
```

---

### GET /admin/audit-logs

Get anonymized audit logs.

**Headers:** `Authorization: Bearer <token>`

**Query Parameters:**

- `limit` (optional, default: 100)
- `offset` (optional, default: 0)
- `action` (optional): Filter by action type
- `startDate` (optional): ISO date string
- `endDate` (optional): ISO date string

**Response:**

```json
{
  "success": true,
  "data": {
    "logs": [
      {
        "id": "uuid",
        "user_id_hash": "hashed_user_id",
        "action": "login",
        "resource_type": "user",
        "resource_id": "uuid",
        "status": "success",
        "metadata": {},
        "created_at": "2025-11-17T12:00:00Z"
      }
    ],
    "total": 150
  }
}
```

---

### GET /admin/stats

Get system statistics.

**Headers:** `Authorization: Bearer <token>`

**Response:**

```json
{
  "success": true,
  "data": {
    "users": {
      "total_users": "100",
      "verified_users": "95",
      "accessibility_users": "98"
    },
    "transactions": {
      "total_transactions": "500",
      "completed_transactions": "490",
      "failed_transactions": "10",
      "total_volume": 2500000.0
    },
    "testAccounts": {
      "total_test_accounts": "20",
      "consented_accounts": "18",
      "completed_studies": "5"
    },
    "timestamp": "2025-11-17T12:00:00Z"
  }
}
```

---

## Error Responses

All errors follow this format:

```json
{
  "success": false,
  "message": "Error description"
}
```

### Common HTTP Status Codes

- `200` - Success
- `201` - Created
- `400` - Bad Request (validation errors)
- `401` - Unauthorized (invalid or missing token)
- `403` - Forbidden (insufficient permissions)
- `404` - Not Found
- `409` - Conflict (e.g., user already exists)
- `423` - Locked (account temporarily locked)
- `429` - Too Many Requests (rate limit exceeded)
- `500` - Internal Server Error

---

## Rate Limiting

- General API: 100 requests per 15 minutes per IP
- Authentication: 5 attempts per 15 minutes per IP
- Transactions: 10 requests per minute per user

---

## Voice-Friendly Responses

Many endpoints include an `audioMessage` field optimized for text-to-speech output, designed for accessibility.
