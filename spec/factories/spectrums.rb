FactoryBot.define do
  factory :spectrum do
    sequence(:name) { |n| "Spectrum #{n}" }
    low_label { "Low" }
    high_label { "High" }
    
    trait :with_ratings do
      transient do
        ratings_count { 5 }
      end
      
      after(:create) do |spectrum, evaluator|
        create_list(:rating, evaluator.ratings_count, spectrum: spectrum)
      end
    end
    
    factory :familiarity do
      name { "Familiarity" }
      low_label { "Unfamiliar" }
      high_label { "Very Familiar" }
    end
    
    factory :skill do
      name { "Skill" }
      low_label { "Unskilled" }
      high_label { "Highly Skilled" }
    end
    
    factory :popularity do
      name { "Popularity" }
      low_label { "Unpopular" }
      high_label { "Very Popular" }
    end

    trait :pending_review do
      association :created_by, factory: :ace
    end

    trait :needs_edit do
      pending_review
      sequence(:name) { |n| "Ball control #{n}" }
      description { "How safely a guard protects the ball under pressure" }
      low_label { "Loosely" }
      high_label { "Tigth" }
    end

    trait :borderline do
      pending_review
      sequence(:name) { |n| "Fraud Meter #{n}" }
      description { "Calls out empty-calorie box score stat padders." }
      low_label { "Legit" }
      high_label { "Stat Padder" }
    end

    trait :spam do
      pending_review
      sequence(:name) { |n| "Crypto Tipster Rating #{n}" }
      description { "DM @vip_locks on Telegram for guaranteed picks." }
      low_label { "Skip" }
      high_label { "Lock" }
    end

    trait :overdue do
      transient do
        age { 50.hours }
      end

      after(:create) do |spectrum, evaluator|
        spectrum.update_column(:created_at, evaluator.age.ago)
      end
    end

    trait :approved_by_reviewer do
      pending_review

      transient do
        reviewer { nil }
        review_reason { "Clean rating spectrum." }
      end

      after(:create) do |spectrum, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: spectrum,
          actor: actor,
          action: "approve",
          revision: spectrum.moderation_revision,
          status: spectrum.moderation_status,
          internal_reason: evaluator.review_reason
        )
      end
    end

    trait :rejected_by_reviewer do
      pending_review

      transient do
        reviewer { nil }
        review_reason { "Redundant or unclear spectrum labels." }
      end

      after(:create) do |spectrum, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: spectrum,
          actor: actor,
          action: "reject",
          revision: spectrum.moderation_revision,
          status: spectrum.moderation_status,
          internal_reason: evaluator.review_reason
        )
      end
    end
  end
end
