FactoryBot.define do
  factory :ace do
    sequence(:email) { |n| "ace#{n}@example.com" }
    sequence(:username) { |n| "courtside_#{n}" }
    display_name { "Tess Moreno" }
    password { "password123" }
    password_confirmation { "password123" }
    confirmed_at { Time.current }

    trait :unconfirmed do
      confirmed_at { nil }
    end

    trait :without_identity do
      username { nil }
      display_name { nil }
      to_create { |ace| ace.save! validate: false }
    end

    trait :admin do
      role { "admin" }
    end

    trait :moderator do
      role { "moderator" }
    end

    trait :suspended do
      suspended_at { 1.day.ago }
    end

    trait :with_credit do
      transient do
        credit_cents { 2000 }
      end

      after(:create) do |ace, evaluator|
        CreditAccount.for(ace).apply!(
          source: ace,
          kind: "factory_credit_#{SecureRandom.hex(6)}",
          available_delta: evaluator.credit_cents
        )
      end
    end

    trait :with_goals do
      transient do
        goals_count { 3 }
      end

      after(:create) do |ace, evaluator|
        create_list(:goal, evaluator.goals_count, ace: ace)
      end
    end
  end
end
