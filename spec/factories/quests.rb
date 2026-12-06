FactoryBot.define do
  factory :quest do
    sequence(:name) { |n| "Test Quest #{n}" }
    description { "This is a test quest description" }
    
    # Define a trait for quests with achievements
    trait :with_achievements do
      transient do
        achievements_count { 3 }
        required_count { 2 }
      end
      
      after(:create) do |quest, evaluator|
        achievements = create_list(:achievement, evaluator.achievements_count)
        
        # Add some as required achievements
        achievements.take(evaluator.required_count).each_with_index do |achievement, index|
          quest.add_achievement(achievement, position: index + 1, required: true)
        end
        
        # Add the rest as optional achievements
        achievements.drop(evaluator.required_count).each_with_index do |achievement, index|
          quest.add_achievement(achievement, position: index + evaluator.required_count + 1, required: false)
        end
      end
    end
    
    # Define a trait for quests with participants
    trait :with_participants do
      transient do
        participants_count { 2 }
      end
      
      after(:create) do |quest, evaluator|
        create_list(:ace, evaluator.participants_count).each do |ace|
          ace.adopt_quest(quest)
        end
      end
    end

    trait :pending_review do
      association :created_by, factory: :ace
    end

    trait :needs_edit do
      pending_review
      sequence(:name) { |n| "playoff Clutch shooters (draft #{n}!!)" }
      description { "needs cleanup - track late game scoring splits & bench impact" }
    end

    trait :borderline do
      pending_review
      sequence(:name) { |n| "Most Overrated Postseason Closers ##{n}" }
      description { "Debates stars whose fourth-quarter efficiency drops in elimination games without personal attacks." }
    end

    trait :spam do
      pending_review
      sequence(:name) { |n| "Free Parlay Locks #{n} - DM @locks4u on Telegram" }
      description { "Guaranteed 10x NBA & NFL locks every night. Send $50 crypto to unlock VIP picks." }
    end

    trait :overdue do
      transient do
        age { 50.hours }
      end

      after(:create) do |quest, evaluator|
        quest.update_column(:created_at, evaluator.age.ago)
      end
    end

    trait :approved_by_reviewer do
      pending_review

      transient do
        reviewer { nil }
        review_reason { "Verified quest scope and clarity." }
      end

      after(:create) do |quest, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: quest,
          actor: actor,
          action: "approve",
          revision: quest.moderation_revision,
          status: quest.moderation_status,
          internal_reason: evaluator.review_reason
        )
      end
    end

    trait :rejected_by_reviewer do
      pending_review

      transient do
        reviewer { nil }
        review_reason { "Off-topic promotional content." }
      end

      after(:create) do |quest, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: quest,
          actor: actor,
          action: "reject",
          revision: quest.moderation_revision,
          status: quest.moderation_status,
          internal_reason: evaluator.review_reason
        )
      end
    end

    trait :hidden_by_reviewer do
      approved_by_reviewer

      transient do
        hide_reason { "Hidden after post-publication policy review." }
      end

      after(:create) do |quest, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: quest,
          actor: actor,
          action: "hide",
          revision: quest.moderation_revision,
          status: quest.moderation_status,
          internal_reason: evaluator.hide_reason
        )
      end
    end

    trait :edited_and_approved do
      needs_edit

      transient do
        reviewer { nil }
        edited_name { nil }
        edited_description { nil }
        review_reason { "Cleaned up formatting and approved." }
      end

      after(:create) do |quest, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::EditAndApprove.call(
          record: quest,
          actor: actor,
          revision: quest.moderation_revision,
          status: quest.moderation_status,
          attributes: {
            name: evaluator.edited_name || quest.name.sub(/ \(draft \d+!!\)\z/, "").capitalize,
            description: evaluator.edited_description || "Track fourth-quarter scoring splits and bench impact in playoff games."
          },
          internal_reason: evaluator.review_reason
        )
      end
    end
  end
end
