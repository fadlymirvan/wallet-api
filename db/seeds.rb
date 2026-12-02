# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

alice = User.find_or_create_by!(email: "alice@example.com") do |u|
  u.name = "Alice"
  u.password = "password123"
end

bob = User.find_or_create_by!(email: "bob@example.com") do |u|
  u.name = "Bob"
  u.password = "password123"
end

Ledger.deposit(wallet: alice.wallet, amount: 10_000, description: "Seed balance", idempotency_key: "seed-alice-initial")
Ledger.deposit(wallet: bob.wallet, amount: 5_000, description: "Seed balance", idempotency_key: "seed-bob-initial")

[
  { symbol: "RELIANCE", name: "Reliance Industries" },
  { symbol: "TCS", name: "Tata Consultancy Services" },
  { symbol: "INFY", name: "Infosys" }
].each do |attrs|
  stock = Stock.find_or_create_by!(symbol: attrs[:symbol]) { |s| s.name = attrs[:name] }
  Ledger.deposit(
    wallet: stock.wallet,
    amount: 1_000_000,
    description: "Initial market liquidity",
    idempotency_key: "seed-stock-#{stock.symbol.downcase}-liquidity"
  )
end

puts "Seeded #{User.count} users, #{Stock.count} stocks, #{Wallet.count} wallets."