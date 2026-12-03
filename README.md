# Wallet API

Internal wallet transactional system and stock trading API built with Ruby on Rails.

## Requirements

- **Ruby:** `3.4.13` (see `.ruby-version`)
- **Rails:** `8.1` (API-only)
- **Database:** SQLite3

## Setup

```bash
cd wallet_api
bundle install

# Optional: copy env defaults (Yahoo Finance works without an API key)
cp .env.example .env

# Create database, run migrations, and load seed data
bin/rails db:prepare
bin/rails db:seed

# Start the server (default: http://localhost:3000)
bin/rails server
```

Run the test suite:

```bash
bin/rails test
```

### Seeded Data

`bin/rails db:seed` creates:
- **Users** (password: `password123`):
  - `alice@example.com` (initial balance: `10000.00`)
  - `bob@example.com` (initial balance: `5000.00`)
- **Stocks** (initial liquidity: `1000000.00` each): `AAPL`, `MSFT`, `GOOGL`

## Stock Price Provider (Why Yahoo Finance?)

The original RapidAPI listing (https://rapidapi.com/suneetk92/api/latest-stock-price) is discontinued, and unofficial clones on RapidAPI fail upstream with `HTTP 401 Invalid API key`.

To keep `LatestStockPrice` (`lib/latest_stock_price.rb`) working out of the box with the same `price`, `prices`, and `price_all` interface:
- **Active default (`STOCK_PRICE_PROVIDER=yahoo_finance`):** `LatestStockPrice::YahooFinance::Client` uses Yahoo Finance's public chart API (free, no API key required).
- **Deprecated (`STOCK_PRICE_PROVIDER=rapid_api`):** `LatestStockPrice::RapidApi::Client` is kept as a deprecated reference stub that logs a warning and raises `LatestStockPrice::DeprecatedError`.

## Login Flow

Authentication is custom token-based sessions (`User` + `Session`, no external auth gem).

1. **Log in** with email and password to get a Bearer token:
   ```bash
   curl -X POST http://localhost:3000/login \
     -H "Content-Type: application/json" \
     -d '{"email":"alice@example.com","password":"password123"}'
   ```
   Returns `201 Created` with `{ "token": "...", "expires_at": "...", "user": { ... } }`.

2. **Call protected endpoints** with the `Authorization` header:
   ```bash
   curl http://localhost:3000/me \
     -H "Authorization: Bearer <TOKEN>"
   ```

3. **Log out** to invalidate the token:
   ```bash
   curl -X DELETE http://localhost:3000/logout \
     -H "Authorization: Bearer <TOKEN>"
   ```
   Returns `204 No Content`.

*(Optional: you can also create a new account via `POST /register`.)*

## Available API Endpoints

All endpoints except `GET /up`, `POST /register`, and `POST /login` require `Authorization: Bearer <TOKEN>`.

| Group | Method & Path | Auth Required | Description |
| --- | --- | --- | --- |
| **Health** | `GET /up` | No | Rails health check |
| **Auth** | `POST /register` | No | Create a new user & wallet (`name`, `email`, `password`, `password_confirmation`) |
| | `POST /login` | No | Log in and receive a Bearer token (`email`, `password`) |
| | `GET /me` | Yes | Show current authenticated user & session expiry |
| | `DELETE /logout` | Yes | Log out and invalidate the current session |
| **Wallets** | `GET /wallets` | Yes | List all wallets with computed balances |
| | `GET /wallets/:id` | Yes | Show a wallet and its computed balance |
| | `GET /wallets/:wallet_id/transactions` | Yes | List transaction history for a wallet |
| **Transactions** | `POST /transactions/credit` | Yes | Deposit into a wallet (`target_wallet_id`, `amount`, optional `description`, `idempotency_key`) |
| | `POST /transactions/debit` | Yes | Withdraw from a wallet (`source_wallet_id`, `amount`, optional `description`, `idempotency_key`) |
| | `POST /transactions/transfer` | Yes | Transfer between wallets (`source_wallet_id`, `target_wallet_id`, `amount`, optional `description`, `idempotency_key`) |
| **Stocks** | `GET /stocks` | Yes | List registered stocks and their wallet balances |
| | `GET /stocks/price?symbol=AAPL` | Yes | Fetch live quote for a single symbol |
| | `GET /stocks/prices?symbols=AAPL,MSFT` | Yes | Fetch live quotes for multiple symbols |
| | `GET /stocks/price_all` | Yes | Fetch live quotes for the configured default watchlist |
| | `GET /stocks/holdings` | Yes | List current user's stock holdings |
| | `POST /stocks/:symbol/buy` | Yes | Buy shares (`quantity`, optional `idempotency_key`) — transfers `User` → `Stock` wallet |
| | `POST /stocks/:symbol/sell` | Yes | Sell shares (`quantity`, optional `idempotency_key`) — transfers `Stock` → `User` wallet |
