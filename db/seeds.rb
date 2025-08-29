# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Starting seeding process..."

# Clear existing data in development to avoid duplicates
if Rails.env.development?
  puts "Clearing existing demo data..."
  Session.destroy_all
  Transaction.destroy_all
  Wallet.destroy_all
  User.destroy_all
  Team.destroy_all
  Stock.destroy_all
end

# Create Demo Users
puts "Creating demo users..."

demo_users = [
  {
    name: "Alice Johnson",
    email: "alice@demo.com",
    password: "password123",
    initial_balance: 5000.0
  },
  {
    name: "Bob Smith", 
    email: "bob@demo.com",
    password: "password123",
    initial_balance: 3000.0
  },
  {
    name: "Carol Davis",
    email: "carol@demo.com", 
    password: "password123",
    initial_balance: 7500.0
  }
]

users = demo_users.map do |user_data|
  user = User.find_or_create_by!(email: user_data[:email]) do |u|
    u.name = user_data[:name]
    u.password = user_data[:password]
  end
  
  # Set initial balance
  user.wallet.update!(balance: user_data[:initial_balance])
  puts "  ✅ Created user: #{user.name} (#{user.email}) - Balance: $#{user.wallet.balance}"
  user
end

# Create Demo Teams
puts "Creating demo teams..."

demo_teams = [
  {
    name: "Engineering Team",
    initial_balance: 15000.0
  },
  {
    name: "Marketing Team",
    initial_balance: 8000.0
  },
  {
    name: "Sales Team", 
    initial_balance: 12000.0
  }
]

teams = demo_teams.map do |team_data|
  team = Team.find_or_create_by!(name: team_data[:name])
  team.wallet.update!(balance: team_data[:initial_balance])
  puts "  ✅ Created team: #{team.name} - Balance: $#{team.wallet.balance}"
  team
end

# Create Demo Stocks
puts "📈 Creating demo stocks..."

demo_stocks = [
  {
    symbol: "AAPL",
    name: "Apple Inc.",
    initial_balance: 25000.0
  },
  {
    symbol: "GOOGL", 
    name: "Alphabet Inc.",
    initial_balance: 18000.0
  },
  {
    symbol: "MSFT",
    name: "Microsoft Corporation", 
    initial_balance: 22000.0
  },
  {
    symbol: "TSLA",
    name: "Tesla Inc.",
    initial_balance: 10000.0
  }
]

stocks = demo_stocks.map do |stock_data|
  stock = Stock.find_or_create_by!(symbol: stock_data[:symbol]) do |s|
    s.name = stock_data[:name]
  end
  stock.wallet.update!(balance: stock_data[:initial_balance])
  puts "  ✅ Created stock: #{stock.symbol} (#{stock.name}) - Balance: $#{stock.wallet.balance}"
  stock
end

# Create Demo Transactions
puts "Creating demo transactions..."

# User transactions - Deposits
puts "  Creating deposits..."
WalletService.deposit(users[0].wallet, 1000.0, { description: "Initial deposit", source: "bank_transfer" })
WalletService.deposit(users[1].wallet, 500.0, { description: "Salary deposit", source: "payroll" })
WalletService.deposit(users[2].wallet, 2000.0, { description: "Bonus payment", source: "company" })

# Team transactions - Deposits  
WalletService.deposit(teams[0].wallet, 5000.0, { description: "Project funding", source: "budget_allocation" })
WalletService.deposit(teams[1].wallet, 3000.0, { description: "Campaign budget", source: "quarterly_budget" })

# Stock transactions - Deposits
WalletService.deposit(stocks[0].wallet, 10000.0, { description: "Investment capital", source: "ipo_proceeds" })
WalletService.deposit(stocks[1].wallet, 7500.0, { description: "Additional funding", source: "series_b" })

puts "  📤 Creating withdrawals..."
# User withdrawals
WalletService.withdraw(users[0].wallet, 500.0, { description: "ATM withdrawal", purpose: "cash_out" })
WalletService.withdraw(users[2].wallet, 1000.0, { description: "Bill payment", purpose: "utilities" })

# Team withdrawals
WalletService.withdraw(teams[0].wallet, 2000.0, { description: "Equipment purchase", purpose: "infrastructure" })
WalletService.withdraw(teams[1].wallet, 1500.0, { description: "Ad spend", purpose: "marketing_campaign" })

puts "  🔄 Creating transfers..."
# User to user transfers
WalletService.transfer(users[0].wallet, users[1].wallet, 300.0, { 
  description: "Lunch money", 
  transfer_type: "personal" 
})

WalletService.transfer(users[2].wallet, users[0].wallet, 750.0, { 
  description: "Shared project expense", 
  transfer_type: "business" 
})

# User to team transfers
WalletService.transfer(users[0].wallet, teams[0].wallet, 200.0, { 
  description: "Team lunch contribution", 
  transfer_type: "contribution" 
})

WalletService.transfer(users[1].wallet, teams[1].wallet, 150.0, { 
  description: "Marketing event sponsorship", 
  transfer_type: "sponsorship" 
})

# Team to team transfers
WalletService.transfer(teams[0].wallet, teams[1].wallet, 1000.0, { 
  description: "Cross-team collaboration budget", 
  transfer_type: "internal_budget" 
})

# Stock to user transfers (dividend payments)
WalletService.transfer(stocks[0].wallet, users[0].wallet, 100.0, { 
  description: "Dividend payment Q3", 
  transfer_type: "dividend" 
})

WalletService.transfer(stocks[1].wallet, users[1].wallet, 85.0, { 
  description: "Dividend payment Q3", 
  transfer_type: "dividend" 
})

WalletService.transfer(stocks[0].wallet, users[2].wallet, 120.0, { 
  description: "Dividend payment Q3", 
  transfer_type: "dividend" 
})

# User to stock transfers (investments)
WalletService.transfer(users[0].wallet, stocks[2].wallet, 500.0, { 
  description: "Stock investment", 
  transfer_type: "investment" 
})

WalletService.transfer(users[2].wallet, stocks[3].wallet, 1200.0, { 
  description: "Portfolio diversification", 
  transfer_type: "investment" 
})

# Complex multi-hop transfers
WalletService.transfer(teams[2].wallet, users[1].wallet, 800.0, { 
  description: "Sales commission", 
  transfer_type: "commission" 
})

WalletService.transfer(stocks[1].wallet, teams[0].wallet, 2500.0, { 
  description: "R&D investment", 
  transfer_type: "corporate_investment" 
})

puts "Creating summary report..."

# Print final balances
puts "\n" + "="*60
puts "FINAL WALLET BALANCES"
puts "="*60

puts "\n👥 USERS:"
users.each do |user|
  user.wallet.reload
  puts "  #{user.name.ljust(20)} | $#{user.wallet.balance.to_s.rjust(10)} | #{user.wallet.transactions.count} transactions"
end

puts "\n TEAMS:"
teams.each do |team|
  team.wallet.reload
  puts "  #{team.name.ljust(20)} | $#{team.wallet.balance.to_s.rjust(10)} | #{team.wallet.transactions.count} transactions"
end

puts "\n STOCKS:"
stocks.each do |stock|
  stock.wallet.reload
  puts "  #{stock.symbol.ljust(5)} #{stock.name.ljust(15)} | $#{stock.wallet.balance.to_s.rjust(10)} | #{stock.wallet.transactions.count} transactions"
end

# Transaction summary
total_transactions = Transaction.count
deposits = Deposit.count
withdrawals = Withdraw.count
transfers = Transfer.count

puts "\n TRANSACTION SUMMARY:"
puts "  Total Transactions: #{total_transactions}"
puts "  Deposits: #{deposits}"
puts "  Withdrawals: #{withdrawals}"
puts "  Transfers: #{transfers}"

puts "\n✅ Seeding completed successfully!"
puts "🔗 You can now test the API with these demo accounts:"
puts "   • alice@demo.com / password123"
puts "   • bob@demo.com / password123" 
puts "   • carol@demo.com / password123"
