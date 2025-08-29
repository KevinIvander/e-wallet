# 🏦 Wallet API - Copy-Paste Curl Examples

Ready-to-use curl commands for testing the Wallet API.

## 🚀 Quick Start

1. Start the server: `rails server`
2. Seed demo data: `rails db:seed`
3. Copy and paste the commands below!

---

## 🔐 Authentication

### Login and Get Token
```bash
# Login as Alice
curl -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "alice@demo.com",
    "password": "password123"
  }'
```

### Save Token for Reuse
```bash
# Save token to environment variable
export TOKEN=$(curl -s -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{"email": "alice@demo.com", "password": "password123"}' | \
  jq -r '.access_token')

echo "🔑 Token: $TOKEN"
```

---

## 💰 Wallet Operations

### Check Balance
```bash
curl -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $TOKEN"
```

### View Transaction History
```bash
curl -X GET http://localhost:3000/wallets/transactions \
  -H "Authorization: Bearer $TOKEN" | jq
```

### Deposit Money
```bash
curl -X POST http://localhost:3000/wallets/deposit \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 500.0
  }'
```

### Withdraw Money
```bash
curl -X POST http://localhost:3000/wallets/withdraw \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 100.0
  }'
```

### Transfer Money
```bash
# Get target wallet ID from transaction history first, then:
curl -X POST http://localhost:3000/wallets/transfer \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "target_wallet_id": 2,
    "amount": 250.0
  }'
```

---

## 🔄 Token Management

### Refresh Access Token
```bash
# Replace REFRESH_TOKEN with the one from login response
curl -X POST http://localhost:3000/refresh \
  -H "Content-Type: application/json" \
  -d '{
    "refresh_token": "REFRESH_TOKEN_FROM_LOGIN"
  }'
```

### Logout
```bash
curl -X POST http://localhost:3000/logout \
  -H "Authorization: Bearer $TOKEN"
```

---

## 🔄 Complete Workflow Example

Copy and run this entire block:

```bash
# Step 1: Login and save token
export TOKEN=$(curl -s -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{"email": "alice@demo.com", "password": "password123"}' | \
  jq -r '.access_token')

echo "🔑 Login successful! Token: ${TOKEN:0:20}..."

# Step 2: Check initial balance
echo "💰 Initial Balance:"
curl -s -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $TOKEN" | jq

# Step 3: Make a deposit
echo "📥 Making $1000 deposit..."
curl -s -X POST http://localhost:3000/wallets/deposit \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"amount": 1000.0}' | jq

# Step 4: Check new balance
echo "💰 New Balance:"
curl -s -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $TOKEN" | jq

# Step 5: Make a withdrawal
echo "📤 Making $200 withdrawal..."
curl -s -X POST http://localhost:3000/wallets/withdraw \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"amount": 200.0}' | jq

# Step 6: Final balance
echo "💰 Final Balance:"
curl -s -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $TOKEN" | jq

# Step 7: View transaction history
echo "📋 Recent Transactions:"
curl -s -X GET http://localhost:3000/wallets/transactions \
  -H "Authorization: Bearer $TOKEN" | \
  jq '.transactions[0:3] | .[] | {type: .type, amount: .amount, created_at: .created_at}'
```

---

## 👥 Test Different Users

### Login as Bob
```bash
export BOB_TOKEN=$(curl -s -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{"email": "bob@demo.com", "password": "password123"}' | \
  jq -r '.access_token')

curl -s -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $BOB_TOKEN" | jq
```

### Login as Carol
```bash
export CAROL_TOKEN=$(curl -s -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{"email": "carol@demo.com", "password": "password123"}' | \
  jq -r '.access_token')

curl -s -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $CAROL_TOKEN" | jq
```

### Transfer Between Users
```bash
# Transfer from Alice to Bob (get Bob's wallet ID from his transaction history)
curl -X POST http://localhost:3000/wallets/transfer \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "target_wallet_id": 2,
    "amount": 100.0
  }'
```

---

## 🧪 Error Testing

### Test Invalid Credentials
```bash
curl -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "invalid@demo.com",
    "password": "wrongpassword"
  }'
```

### Test Unauthorized Access
```bash
curl -X GET http://localhost:3000/wallets/balance
# Should return 401 Unauthorized
```

### Test Invalid Amount
```bash
curl -X POST http://localhost:3000/wallets/deposit \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": -100.0
  }'
```

### Test Insufficient Funds
```bash
curl -X POST http://localhost:3000/wallets/withdraw \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 999999.0
  }'
```

---

## 📊 Useful One-Liners

### Save Token to File
```bash
curl -s -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{"email": "alice@demo.com", "password": "password123"}' | \
  jq -r '.access_token' > token.txt
```

### Use Saved Token
```bash
curl -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $(cat token.txt)" | jq
```

### Pretty Print Balance Only
```bash
curl -s -X GET http://localhost:3000/wallets/balance \
  -H "Authorization: Bearer $TOKEN" | \
  jq -r '"Balance: $" + (.balance | tostring)'
```

### Count Transactions
```bash
curl -s -X GET http://localhost:3000/wallets/transactions \
  -H "Authorization: Bearer $TOKEN" | \
  jq -r '"Total transactions: " + (.transactions | length | tostring)'
```

---

## 💡 Pro Tips

- **Install jq**: `brew install jq` (macOS) or `apt install jq` (Ubuntu)
- **Replace localhost:3000** with your actual server URL
- **Demo passwords** are all `password123`
- **Check server logs** for detailed request information
- **Use `-s` flag** with curl for silent mode (no progress bar)
- **Pipe to `jq`** for pretty JSON formatting

---

## 🏦 Demo Accounts

| User | Email | Password | Starting Balance |
|------|-------|----------|-----------------|
| Alice | alice@demo.com | password123 | ~$5,350 |
| Bob | bob@demo.com | password123 | ~$4,535 |
| Carol | carol@demo.com | password123 | ~$6,670 |

*Note: Balances may vary based on seed data transactions*

---

## 🎯 Happy Testing!

Start with the **Complete Workflow Example** above for a quick demo of all features!