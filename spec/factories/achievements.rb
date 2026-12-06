FactoryBot.define do
  factory :achievement do
    sequence(:name) { |n| "Achievement #{n}" }
    description { "Test achievement description" }
    
    # Create a simple target for the polymorphic association
    after(:build) do |achievement|
      # If no target is set, create a minimal sport as the target
      if achievement.target.nil?
        # Create a sport directly without using the factory to avoid circular dependencies
        sport = Sport.create!(name: "Test Sport #{rand(1000)}")
        achievement.target = sport
      end
    end
    
    # Define traits for different target types
    trait :for_player do
      after(:build) do |achievement|
        # Create a sport first
        sport = Sport.create!(name: "Test Sport #{rand(1000)}")
        # Create a team with that sport
        team = Team.create!(name: "Test Team #{rand(1000)}", sport: sport)
        # Create a player with that team
        player = Player.create!(first_name: "Player", last_name: "#{rand(1000)}", team: team)
        achievement.target = player
      end
    end
    
    trait :for_team do
      after(:build) do |achievement|
        # Create a sport first
        sport = Sport.create!(name: "Test Sport #{rand(1000)}")
        # Create a team with that sport
        team = Team.create!(name: "Test Team #{rand(1000)}", sport: sport)
        achievement.target = team
      end
    end
    
    trait :for_sport do
      after(:build) do |achievement|
        sport = Sport.create!(name: "Test Sport #{rand(1000)}")
        achievement.target = sport
      end
    end

    trait :pending_review do
      association :created_by, factory: :ace
    end

    trait :needs_edit do
      pending_review
      sequence(:name) { |n| "rookie breakouts tracker (wip #{n})" }
      description { "needs tighter wording - follow second-year contributors before all star break" }
    end

    trait :spam do
      pending_review
      sequence(:name) { |n| "VIP Promo Code #{n} - Free Jersey Giveaway" }
      description { "Click external link and pay shipping in crypto to claim." }
    end

    trait :overdue do
      transient do
        age { 50.hours }
      end

      after(:create) do |achievement, evaluator|
        achievement.update_column(:created_at, evaluator.age.ago)
      end
    end

    trait :approved_by_reviewer do
      pending_review

      transient do
        reviewer { nil }
        review_reason { "Achievement criteria look clear." }
      end

      after(:create) do |achievement, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: achievement,
          actor: actor,
          action: "approve",
          revision: achievement.moderation_revision,
          status: achievement.moderation_status,
          internal_reason: evaluator.review_reason
        )
      end
    end

    trait :rejected_by_reviewer do
      pending_review

      transient do
        reviewer { nil }
        review_reason { "Unclear achievement target." }
      end

      after(:create) do |achievement, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: achievement,
          actor: actor,
          action: "reject",
          revision: achievement.moderation_revision,
          status: achievement.moderation_status,
          internal_reason: evaluator.review_reason
        )
      end
    end
  end
end
