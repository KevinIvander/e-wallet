# 🏦 Wallet API

A robust Ruby on Rails wallet system with JWT authentication, multi-user support, and comprehensive transaction management.

## 🚀 Features

- **Multi-entity Wallets**: Users, Teams, and Stocks can all have wallets
- **Transaction Types**: Deposits, Withdrawals, and Transfers with STI pattern
- **JWT Authentication**: Secure token-based auth with refresh tokens
- **Service Objects**: Clean business logic separation
- **Polymorphic Design**: Flexible wallet ownership model
- **Stock Prices API**: Real-time stock prices via RapidAPI integration
- **API Versioning**: Support for multiple API versions (/api/v1/)
- **Comprehensive Testing**: 249+ RSpec tests with 100% pass rate
- **External API Integration**: Custom HTTP client with error handling
- **PostgreSQL**: Production-ready database

## 🛠️ Tech Stack

- **Ruby**: 3.x
- **Rails**: 7.2.x
- **Database**: PostgreSQL
- **Authentication**: JWT with bcrypt
- **Testing**: RSpec, FactoryBot, Shoulda-matchers
- **External APIs**: RapidAPI for stock prices, Custom HTTP client library
- **API Design**: RESTful with versioning support

## ⚡ Quick Start

### 1. Setup
```bash
# Clone and setup
bundle install
cp .env.example .env  # Configure your PostgreSQL connection

# Database
rails db:create db:migrate db:seed

# Run tests
bundle exec rspec

# Start server
rails server
```

### 2. Try the API
```bash
# Login and get token
curl -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{"email": "alice@demo.com", "password": "password123"}'

# Use token (save from login response)
export TOKEN="your_token_here"

# Check balance
curl -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $TOKEN"
```

## 📋 API Endpoints

### Authentication
- `POST /login` - Login and get JWT tokens
- `POST /logout` - Logout and invalidate session
- `POST /refresh` - Refresh access token

### Wallet Operations
- `GET /wallets/balance` - Check current balance
- `GET /wallets/transactions` - View transaction history
- `POST /wallets/deposit` - Add money to wallet
- `POST /wallets/withdraw` - Remove money from wallet
- `POST /wallets/transfer` - Transfer money between wallets

### Stock Prices (External API Integration)
- `GET /stock_prices/equities` - Get all available stock equities
- `GET /stock_prices/price/:symbol` - Get price for single stock (e.g., AAPL)
- `POST /stock_prices/prices` - Get prices for multiple stocks
- `GET /stock_prices/all` - Get all available stock prices
- `GET /stock_prices/portfolio` - Get prices for your portfolio stocks
- `GET /stock_prices/portfolio/:user_id` - Get prices for specific user portfolio
- `GET /stock_prices/watchlist` - Get prices for system watchlist stocks

### API v1 (Versioned Endpoints)
All stock price endpoints are also available under `/api/v1/` prefix:
- `GET /api/v1/stock_prices/*` - Same as above with version info in response
- Include `"version": "v1"` field in all JSON responses

## 📚 Detailed Examples

For complete copy-paste curl examples, see **[STOCK_PRICES_CURL_EXAMPLES.md](STOCK_PRICES_CURL_EXAMPLES.md)**

### Quick Wallet Test Workflow:
```bash
# Complete wallet workflow example
export TOKEN=$(curl -s -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{"email": "alice@demo.com", "password": "password123"}' | \
  jq -r '.access_token')

curl -s -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $TOKEN" | jq

curl -s -X POST http://localhost:3000/wallets/deposit \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"amount": 1000.0}' | jq
```

### Stock Prices API Examples:
```bash
# Get single stock price
curl -X GET http://localhost:3000/stock_prices/price/AAPL \
  -H "Authorization: Bearer $TOKEN" | jq

# Get multiple stock prices
curl -X POST http://localhost:3000/stock_prices/prices \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"symbols": ["AAPL", "GOOGL", "MSFT"]}' | jq

# Get your portfolio prices
curl -X GET http://localhost:3000/stock_prices/portfolio \
  -H "Authorization: Bearer $TOKEN" | jq

# Get watchlist (system stocks)
curl -X GET http://localhost:3000/stock_prices/watchlist \
  -H "Authorization: Bearer $TOKEN" | jq
```

## 🏗️ Architecture

### Models
```
User ──┐
Team ──┼── Wallet ── Transaction (STI)
Stock ─┘              ├── Deposit
                       ├── Withdraw
                       └── Transfer
Session (JWT storage)
```

### Key Components
- **WalletService**: Business logic for all wallet operations
- **ApplicationController**: JWT authentication middleware
- **Session Model**: Secure token storage and management
- **Transaction STI**: Clean separation of transaction types
- **LatestStockPrice Client**: Custom HTTP client for external stock price API
- **StockPricesController**: Endpoints for stock price data with comprehensive error handling

### Design Patterns
- **Single Table Inheritance** for transactions
- **Polymorphic Associations** for wallet ownership
- **Service Objects** for business logic
- **Row Locking** for concurrent safety

## 🧪 Testing

```bash
# Run all tests
bundle exec rspec

# Run specific test suites
bundle exec rspec spec/models/
bundle exec rspec spec/services/
bundle exec rspec spec/requests/

# Test coverage and results
# 235+ examples, 0 failures
# Models, Services, Controllers, Integration tests
```

## 🔧 Configuration

### Environment Variables
```bash
# Database Configuration
DATABASE_HOST=localhost
DATABASE_PORT=5432
DATABASE_USERNAME=postgres
DATABASE_PASSWORD=admin
DATABASE_NAME=postgres

# JWT Configuration
JWT_SECRET_KEY=your-super-secret-jwt-key-here-make-it-long-and-random

# RapidAPI Configuration for Stock Prices
RAPIDAPI_KEY=your-rapidapi-key-here

# External API Configuration (Optional)
LATEST_STOCK_PRICE_API_URL=https://api.example.com
LATEST_STOCK_PRICE_API_KEY=your-api-key-here

# Development Settings
RAILS_ENV=development
```

### Stock Prices API Setup
1. Sign up at [RapidAPI](https://rapidapi.com/)
2. Subscribe to a stock prices API
3. Add your `RAPIDAPI_KEY` to `.env` file
4. Test with: `GET /stock_prices/equities`

### Demo Accounts
| User | Email | Password |
|------|-------|----------|
| Alice | alice@demo.com | password123 |
| Bob | bob@demo.com | password123 |
| Carol | carol@demo.com | password123 |

## 📁 Project Structure

```
app/
├── controllers/         # API endpoints
├── models/             # Data models
├── services/           # Business logic
├── middleware/         # Custom middleware
lib/
├── latest_stock_price/ # Custom API client
spec/
├── models/            # Model tests
├── services/          # Service tests
├── requests/          # Integration tests
└── support/           # Test helpers
```

## 🚀 Deployment

The app is designed for production deployment with:
- PostgreSQL database
- Environment-based configuration
- JWT stateless authentication
- Docker support (Dockerfile included)
- Comprehensive logging

## 🔒 Security Features

- **Password Encryption**: bcrypt hashing
- **JWT Tokens**: Secure stateless authentication
- **CSRF Protection**: Disabled for API-only usage
- **Session Management**: Database-stored token hashes
- **Input Validation**: Strong model validations
- **Authorization**: User-scoped wallet access

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Add comprehensive tests
4. Ensure all tests pass
5. Submit pull request

## 📄 License

This project is available as open source under the terms of the MIT License.
