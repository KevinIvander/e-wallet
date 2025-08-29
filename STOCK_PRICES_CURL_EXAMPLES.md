# Stock Prices API - Ready to Copy Curl Commands

## 1. Login First (get your access token)

```bash
curl -X POST http://localhost:3000/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "alice@demo.com",
    "password": "password123"
  }'
```

**Copy the `access_token` from response and replace `YOUR_TOKEN` below**

---

## 2. Get All Stock Equities

```bash
curl -X GET http://localhost:3000/stock_prices/equities \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

## 3. Get Price for Single Stock (AAPL)

```bash
curl -X GET http://localhost:3000/stock_prices/price/AAPL \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

## 4. Get Prices for Multiple Stocks

```bash
curl -X POST http://localhost:3000/stock_prices/prices \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "symbols": ["AAPL", "GOOGL", "MSFT", "TSLA"]
  }'
```

---

## 5. Get All Stock Prices

```bash
curl -X GET http://localhost:3000/stock_prices/all \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

## 6. Get Your Portfolio Prices

```bash
curl -X GET http://localhost:3000/stock_prices/portfolio \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

## 7. Get Specific User Portfolio (User ID: 1)

```bash
curl -X GET http://localhost:3000/stock_prices/portfolio/1 \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

## 8. Get Watchlist Prices (All System Stocks)

```bash
curl -X GET http://localhost:3000/stock_prices/watchlist \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

# API v1 Endpoints (with versioning)

## 9. API v1 - Get All Equities

```bash
curl -X GET http://localhost:3000/api/v1/stock_prices/equities \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

## 10. API v1 - Get Price for AAPL

```bash
curl -X GET http://localhost:3000/api/v1/stock_prices/price/AAPL \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

## 11. API v1 - Get Multiple Prices

```bash
curl -X POST http://localhost:3000/api/v1/stock_prices/prices \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "symbols": ["AAPL", "GOOGL"]
  }'
```

---

## 12. API v1 - Get Watchlist

```bash
curl -X GET http://localhost:3000/api/v1/stock_prices/watchlist \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

---

# Test Error Cases

## Unauthorized (without token)
```bash
curl -X GET http://localhost:3000/stock_prices/equities
```

## Invalid symbol (empty)
```bash
curl -X GET http://localhost:3000/stock_prices/price/ \
  -H "Authorization: Bearer YOUR_TOKEN"
```

## Empty symbols array
```bash
curl -X POST http://localhost:3000/stock_prices/prices \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "symbols": []
  }'
```

---

# Quick Setup Notes:
1. Start Rails server: `rails server`
2. Make sure `.env` has `RAPIDAPI_KEY=your_key`
3. Run seed first: `rails db:seed` 
4. Login with demo accounts:
   - alice@demo.com / password123
   - bob@demo.com / password123
   - charlie@demo.com / password123

**All endpoints return JSON and require valid JWT authentication**