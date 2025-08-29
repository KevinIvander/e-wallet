# JWT Authentication API Documentation

## Overview
Sistem authentication menggunakan JWT (JSON Web Token) dengan refresh token mechanism. Semua session disimpan di database dengan hash token untuk keamanan.

## Authentication Flow

### 1. Login
```bash
POST /login
Content-Type: application/json

{
  "email": "user@example.com",
  "password": "password123"
}
```

**Response (Success):**
```json
{
  "message": "Login successful",
  "user": {
    "id": 1,
    "name": "John Doe",
    "email": "user@example.com"
  },
  "access_token": "eyJhbGciOiJIUzI1NiJ9...",
  "refresh_token": "eyJhbGciOiJIUzI1NiJ9...",
  "expires_at": "2025-08-29T10:30:00.000Z"
}
```

**Response (Error):**
```json
{
  "error": "Invalid email or password",
  "code": "INVALID_CREDENTIALS"
}
```

### 2. Access Protected Resources
Untuk semua endpoint yang memerlukan authentication, tambahkan header:
```bash
Authorization: Bearer <access_token>
```

Example:
```bash
GET /wallets
Authorization: Bearer eyJhbGciOiJIUzI1NiJ9...
```

### 3. Refresh Access Token
Ketika access token expired, gunakan refresh token untuk mendapat access token baru:
```bash
POST /refresh
Content-Type: application/json

{
  "refresh_token": "eyJhbGciOiJIUzI1NiJ9..."
}
```

**Response:**
```json
{
  "message": "Token refreshed successfully",
  "access_token": "eyJhbGciOiJIUzI1NiJ9...",
  "expires_at": "2025-08-29T11:30:00.000Z"
}
```

### 4. Logout
```bash
POST /logout
Authorization: Bearer <access_token>
```

**Response:**
```json
{
  "message": "Logout successful"
}
```

## Token Details

### Access Token
- **Expires**: 1 hour
- **Type**: `access`
- **Usage**: Authorization untuk semua protected endpoints
- **Storage**: Hash disimpan di database sessions table

### Refresh Token  
- **Expires**: 30 days
- **Type**: `refresh`
- **Usage**: Generate access token baru
- **Storage**: Hash disimpan di database sessions table

## Security Features

### 1. Password Encryption
- Menggunakan `bcrypt` untuk hash password
- `has_secure_password` di User model

### 2. Token Hashing
- JWT token di-hash dengan SHA256 sebelum disimpan di database
- Tidak menyimpan plain token di database

### 3. Session Management
- Session record dibuat di database setiap login
- Automatic cleanup expired sessions
- User dapat memiliki multiple active sessions

### 4. Middleware Authentication
- `authenticate_request!` before_action di ApplicationController
- Otomatis check JWT token validity
- Verify session existence di database

## Error Codes

| Code | Description | HTTP Status |
|------|-------------|-------------|
| `INVALID_CREDENTIALS` | Email/password salah | 401 |
| `UNAUTHORIZED` | Token invalid/missing | 401 |
| `REFRESH_TOKEN_INVALID` | Refresh token invalid/expired | 401 |
| `NO_SESSION` | Tidak ada session aktif | 400 |

## Example Usage

### 1. Complete Login Flow
```bash
# 1. Login
curl -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "password123"
  }'

# Response: get access_token and refresh_token

# 2. Use access_token for API calls
curl -X GET http://localhost:3000/wallets \
  -H "Authorization: Bearer <access_token>"

# 3. When access_token expires, refresh it
curl -X POST http://localhost:3000/refresh \
  -H "Content-Type: application/json" \
  -d '{
    "refresh_token": "<refresh_token>"
  }'

# 4. Logout
curl -X POST http://localhost:3000/logout \
  -H "Authorization: Bearer <access_token>"
```

### 2. Wallet Operations with JWT
```bash
# Deposit
curl -X POST http://localhost:3000/wallets/1/deposit \
  -H "Authorization: Bearer <access_token>" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 100.00,
    "metadata": {
      "description": "Monthly salary",
      "reference": "SAL-001"
    }
  }'

# Withdraw
curl -X POST http://localhost:3000/wallets/1/withdraw \
  -H "Authorization: Bearer <access_token>" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 50.00,
    "metadata": {
      "description": "ATM withdrawal"
    }
  }'

# Transfer
curl -X POST http://localhost:3000/wallets/1/transfer \
  -H "Authorization: Bearer <access_token>" \
  -H "Content-Type: application/json" \
  -d '{
    "target_wallet_id": 2,
    "amount": 25.00,
    "metadata": {
      "description": "Transfer to friend",
      "reference": "TRF-001"
    }
  }'
```

## Database Schema

### Sessions Table
```sql
CREATE TABLE sessions (
  id bigserial PRIMARY KEY,
  user_id bigint NOT NULL REFERENCES users(id),
  token_hash varchar NOT NULL UNIQUE,
  refresh_token_hash varchar NOT NULL UNIQUE, 
  expires_at timestamp NOT NULL,
  created_at timestamp NOT NULL,
  updated_at timestamp NOT NULL
);

CREATE INDEX index_sessions_on_token_hash ON sessions (token_hash);
CREATE INDEX index_sessions_on_refresh_token_hash ON sessions (refresh_token_hash);
CREATE INDEX index_sessions_on_expires_at ON sessions (expires_at);
```

## Environment Variables
```bash
# .env file
JWT_SECRET_KEY=your-super-secret-jwt-key-change-this-in-production
```

## Background Jobs
- `SessionCleanupJob`: Cleanup expired sessions
- Dapat dijadwalkan dengan cron job atau background job processor

## Testing
Sistem dilengkapi dengan comprehensive tests:
- JWT Service tests
- Session model tests  
- Authentication middleware tests
- Controller integration tests

## Production Considerations

### 1. Security
- Gunakan strong JWT secret key di production
- Implement rate limiting untuk login attempts
- Monitor suspicious authentication activities
- Implement proper HTTPS

### 2. Performance
- Database indexes sudah ada untuk query performance
- Cleanup expired sessions secara berkala
- Consider Redis untuk session storage di high-traffic apps

### 3. Monitoring
- Log authentication events
- Monitor token refresh patterns
- Alert pada multiple failed login attempts

### 4. Scalability
- Sessions disimpan di database, mudah di-scale
- JWT stateless, cocok untuk microservices
- Refresh token mechanism mengurangi database hits

---

## Migration dari Session-based ke JWT

Jika ada sistem lama yang menggunakan Rails session, tidak perlu migration data karena:
1. User password tetap menggunakan `bcrypt`
2. Session table baru untuk JWT tokens
3. Authentication middleware baru handle JWT
4. Old sessions akan expired secara natural