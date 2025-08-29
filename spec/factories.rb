FactoryBot.define do
  factory :user do
    sequence(:name) { |n| "User #{n}" }
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }

    trait :with_balance do
      after(:create) do |user|
        user.wallet.update!(balance: 1000.0)
      end
    end

    trait :with_transactions do
      after(:create) do |user|
        create(:deposit, target_wallet: user.wallet, amount: 500.0)
        create(:withdraw, source_wallet: user.wallet, amount: 100.0)
      end
    end
  end

  factory :team do
    sequence(:name) { |n| "Team #{n}" }

    trait :with_balance do
      after(:create) do |team|
        team.wallet.update!(balance: 5000.0)
      end
    end
  end

  factory :stock do
    sequence(:name) { |n| "Stock Company #{n}" }
    sequence(:symbol) { |n| "STK#{n.to_s.rjust(2, '0')}" }

    trait :with_balance do
      after(:create) do |stock|
        stock.wallet.update!(balance: 100.0)
      end
    end
  end

  factory :wallet do
    association :owner, factory: :user
    balance { 0.0 }

    trait :with_balance do
      balance { 1000.0 }
    end

    trait :user_wallet do
      association :owner, factory: :user
    end

    trait :team_wallet do
      association :owner, factory: :team
    end

    trait :stock_wallet do
      association :owner, factory: :stock
    end
  end

  factory :transaction do
    amount { rand(1.0..1000.0).round(2) }

    factory :deposit do
      type { "Deposit" }
      association :target_wallet, factory: :wallet
      source_wallet { nil }
    end

    factory :withdraw do
      type { "Withdraw" }
      association :source_wallet, factory: :wallet
      target_wallet { nil }
    end

    factory :transfer do
      type { "Transfer" }
      association :source_wallet, factory: :wallet
      association :target_wallet, factory: :wallet

      # Ensure source and target are different
      after(:build) do |transfer|
        if transfer.source_wallet == transfer.target_wallet
          transfer.target_wallet = create(:wallet)
        end
      end
    end
  end

end