# Test Configuration and Commands

## Running Tests

### Full Test Suite
```bash
bundle exec rspec
```

### Specific Test Categories
```bash
# Model tests
bundle exec rspec spec/models/

# Controller tests
bundle exec rspec spec/controllers/

# Service tests
bundle exec rspec spec/services/

# Library tests
bundle exec rspec spec/lib/

# Integration tests
bundle exec rspec spec/requests/

# Performance tests
bundle exec rspec spec/requests/wallet_performance_spec.rb

# Test suite validation
bundle exec rspec spec/test_suite_validation_spec.rb
```

### Individual Test Files
```bash
# User model tests
bundle exec rspec spec/models/user_spec.rb

# Authentication tests
bundle exec rspec spec/requests/authentication_integration_spec.rb

# Wallet operations tests
bundle exec rspec spec/requests/wallet_operations_integration_spec.rb

# JWT service tests
bundle exec rspec spec/services/jwt_service_spec.rb

# Wallet service tests
bundle exec rspec spec/services/wallet_service_spec.rb
```

### Test with Coverage Reports
```bash
# Run with SimpleCov (if added to Gemfile)
COVERAGE=true bundle exec rspec
```

### Parallel Testing
```bash
# Run tests in parallel (requires parallel_tests gem)
bundle exec parallel_rspec spec/
```

## Test Categories

### 1. Unit Tests
- **Models**: User, Team, Stock, Wallet, Transaction, Session
- **Services**: WalletService, JwtService  
- **Libraries**: LatestStockPrice::Client

### 2. Integration Tests
- **Authentication Flow**: Login → Access → Refresh → Logout
- **Wallet Operations**: Deposit → Transfer → Withdraw
- **Error Scenarios**: Invalid credentials, insufficient funds, etc.

### 3. Performance Tests
- **High Volume**: 100+ transactions
- **Concurrent Access**: Multiple simultaneous requests
- **Large Datasets**: 1000+ transaction history
- **Response Times**: < 500ms benchmarks

### 4. Security Tests  
- **Authorization**: User can only access own data
- **JWT Security**: Token validation, expiration
- **Input Validation**: Malformed request handling

### 5. End-to-End Tests
- **Complete Workflows**: Full user journey testing
- **Cross-Model Operations**: Polymorphic wallet operations
- **Error Recovery**: System resilience testing

## Test Data Management

### Factories
- User, Team, Stock, Wallet, Transaction factories
- Traits for different scenarios (with_balance, expired, etc.)
- Polymorphic association handling

### Test Helpers
- **AuthenticationHelpers**: User creation, token generation
- **WalletTestHelpers**: Transaction scenarios, balance verification
- **Mock Helpers**: API response mocking

## Database Testing

### Test Database Setup
```bash
# Setup test database
RAILS_ENV=test bundle exec rails db:create
RAILS_ENV=test bundle exec rails db:migrate

# Reset test database
RAILS_ENV=test bundle exec rails db:reset
```

### Transaction Rollback
- Each test runs in a database transaction
- Automatic rollback after each test
- Clean state for every test

## Continuous Integration

### GitHub Actions Example
```yaml
name: Test Suite
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    services:
      postgres:
        image: postgres:13
        env:
          POSTGRES_PASSWORD: postgres
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
    steps:
      - uses: actions/checkout@v2
      - uses: ruby/setup-ruby@v1
        with:
          bundler-cache: true
      - run: bundle exec rails db:test:prepare
      - run: bundle exec rspec
```

## Test Quality Metrics

### Coverage Goals
- **Model Coverage**: 100% - All validations, associations, callbacks
- **Service Coverage**: 100% - All public methods and error scenarios
- **Controller Coverage**: 90%+ - All endpoints and authentication
- **Integration Coverage**: 80%+ - Key user workflows

### Performance Benchmarks
- **API Response Time**: < 500ms for all endpoints
- **Database Queries**: Optimized to prevent N+1 queries
- **Concurrent Handling**: Support for 50+ simultaneous users
- **Large Dataset**: Handle 10,000+ transactions efficiently

## Debugging Tests

### Failed Test Investigation
```bash
# Run specific failing test with detailed output
bundle exec rspec spec/path/to/failing_spec.rb:line_number --format documentation

# Run with debugger
bundle exec rspec spec/path/to/failing_spec.rb --format documentation --pry
```

### Test Database Investigation
```bash
# Access test database
RAILS_ENV=test bundle exec rails console

# Check test data
RAILS_ENV=test bundle exec rails db
```

## Best Practices

### Test Organization
- One test file per model/service/controller
- Descriptive test names and contexts
- Setup data using factories, not fixtures
- Test both happy path and error scenarios

### Test Performance
- Use `before` blocks for common setup
- Avoid unnecessary database calls
- Use `build` instead of `create` when possible
- Clean up test data automatically

### Test Reliability
- Tests should be independent and idempotent
- No dependency on test execution order
- Mock external API calls
- Use time-based tests carefully

### Test Maintenance
- Keep tests up-to-date with code changes
- Refactor common test patterns into helpers
- Regular review of test coverage
- Remove obsolete tests when refactoring