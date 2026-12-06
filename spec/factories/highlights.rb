FactoryBot.define do
  factory :highlight do
    association :quest
    association :achievement
    position { 1 }
    required { true }
    
    trait :optional do
      required { false }
    end
    
    trait :with_specific_position do
      transient do
        specific_position { 1 }
      end
      
      after(:build) do |highlight, evaluator|
        highlight.position = evaluator.specific_position
      end
    end

    trait :pending_review do
      association :created_by, factory: :ace
    end

    trait :overdue do
      transient do
        age { 50.hours }
      end

      after(:create) do |highlight, evaluator|
        highlight.update_column(:created_at, evaluator.age.ago)
      end
    end

    trait :with_pending_parents do
      pending_review

      after(:build) do |highlight|
        owner = highlight.created_by || FactoryBot.create(:ace)
        highlight.created_by = owner
        highlight.quest = FactoryBot.create(:quest, created_by: owner)
        highlight.achievement = FactoryBot.create(:achievement, created_by: owner)
      end
    end
  end
end
