FactoryBot.define do
  factory :session do
    association :user
    token_hash { SecureRandom.hex(32) }
    refresh_token_hash { SecureRandom.hex(32) }
    expires_at { 24.hours.from_now }

    trait :expired do
      expires_at { 1.hour.ago }
    end

    trait :active do
      expires_at { 24.hours.from_now }
    end
  end
end
