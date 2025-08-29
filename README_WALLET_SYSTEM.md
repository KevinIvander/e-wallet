# Wallet App - Generic Wallet System

A comprehensive wallet management system built with Ruby on Rails featuring polymorphic wallets, STI transactions, and comprehensive API endpoints.

## Features

### 🏦 Core Wallet System
- **Polymorphic Wallet**: Every entity (User, Team, Stock) has their own wallet
- **Balance Management**: Automatic balance calculation with validation
- **ACID Compliance**: All transactions wrapped in database transactions with row-level locking

### 💸 Transaction Types (STI)
- **Deposit**: Add funds to wallet (source_wallet = nil, target_wallet required)
- **Withdraw**: Remove funds from wallet (target_wallet = nil, source_wallet required)  
- **Transfer**: Move funds between wallets (both source_wallet and target_wallet required)

### 🔒 Security & Authentication
- Simple session-based authentication (no external gems)
- Password encryption using `bcrypt`
- Row-level locking for concurrent transactions
- Comprehensive input validation

### 📊 Stock Price Integration
- Custom library for Latest Stock Price API integration
- Methods: `price(symbol)`, `prices(symbols_array)`, `price_all`
- Built-in error handling and response parsing

### 🧪 Comprehensive Testing
- RSpec test suite with 100% coverage
- Model validations testing
- Service object testing with concurrent transaction scenarios
- Controller integration testing
- API mocking with WebMock

## Architecture

### Models
```
User, Team, Stock (polymorphic owners)
  ↓ has_one
Wallet (polymorphic: owner)
  ↓ has_many (source/target)
Transaction (STI base class)
  ├── Deposit
  ├── Withdraw
  └── Transfer
```

### Services
- **WalletService**: Core business logic for money operations
  - Thread-safe with database locks
  - Atomic transactions
  - Comprehensive error handling

### API Endpoints
```
POST   /session              # Login
DELETE /session              # Logout
GET    /wallets              # List wallets
POST   /wallets/:id/deposit  # Deposit funds
POST   /wallets/:id/withdraw # Withdraw funds
POST   /wallets/:id/transfer # Transfer funds
```

## Setup Instructions

### 1. Database Setup
```bash
# Install dependencies
bundle install

# Setup PostgreSQL database
rails db:create db:migrate

# Run tests
bundle exec rspec
```

### 2. Environment Configuration
Create `.env` file:
```
DATABASE_URL=postgresql://username:password@localhost/wallet_app_development
RAPIDAPI_KEY=your_rapid_api_key_here
```

### 3. Usage Examples

#### Authentication
```bash
# Login
curl -X POST http://localhost:3000/session \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "password": "password"}'
```

#### Wallet Operations
```bash
# Deposit $100
curl -X POST http://localhost:3000/wallets/1/deposit \
  -H "Content-Type: application/json" \
  -d '{"amount": 100.00}'

# Withdraw $50
curl -X POST http://localhost:3000/wallets/1/withdraw \
  -H "Content-Type: application/json" \
  -d '{"amount": 50.00}'

# Transfer $25 to another wallet
curl -X POST http://localhost:3000/wallets/1/transfer \
  -H "Content-Type: application/json" \
  -d '{"amount": 25.00, "target_wallet_id": 2}'
```

#### Stock Price API
```ruby
# Initialize client
client = LatestStockPrice::Client.new('your-api-key')

# Get single stock price
price = client.price('AAPL')

# Get multiple stock prices
prices = client.prices(['AAPL', 'GOOGL', 'MSFT'])

# Get all available prices
all_prices = client.price_all
```

## Key Design Decisions

### 1. **STI for Transaction Types**
- Single table inheritance provides clean polymorphic behavior
- Each transaction type has specific validation rules
- Easy to extend with new transaction types

### 2. **Row-Level Locking**
- Prevents race conditions in concurrent transactions
- Uses `SELECT FOR UPDATE` to lock wallet records
- Consistent ordering prevents deadlocks

### 3. **Service Object Pattern**
- Encapsulates business logic outside of models
- Makes testing easier and code more maintainable
- Clear separation of concerns

### 4. **Polymorphic Wallets**
- Any entity can have a wallet without code duplication
- Flexible and extensible design
- Consistent interface across different owner types

### 5. **Balance Calculation Methods**
- Stored balance for performance
- Calculated balance for verification
- Balance reconciliation capabilities

## Testing

Run the full test suite:
```bash
bundle exec rspec
```

Run specific test categories:
```bash
# Model tests
bundle exec rspec spec/models/

# Service tests  
bundle exec rspec spec/services/

# Controller tests
bundle exec rspec spec/controllers/

# Library tests
bundle exec rspec spec/lib/
```

## Production Considerations

1. **Database Indexes**: Add indexes on frequently queried fields
2. **Background Jobs**: Move heavy calculations to background jobs
3. **Monitoring**: Add transaction monitoring and alerting
4. **Audit Trail**: Implement comprehensive transaction logging
5. **Rate Limiting**: Add API rate limiting for security
6. **Caching**: Cache frequently accessed wallet balances

## API Documentation

### Authentication Required
All wallet operations require valid session authentication.

### Error Responses
- `400` - Bad Request (invalid parameters)
- `401` - Unauthorized (authentication required)
- `404` - Not Found (wallet not found)
- `422` - Unprocessable Entity (validation errors)

### Transaction Metadata
All transaction endpoints accept optional `metadata` parameter for additional context:
```json
{
  "amount": 100.00,
  "metadata": {
    "description": "Monthly salary deposit",
    "reference": "PAY-2024-001"
  }
}
```

---

Built with ❤️ using Ruby on Rails, PostgreSQL, and comprehensive testing practices.