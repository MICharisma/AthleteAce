FactoryBot.define do
  factory :shout_out_draft do
    association :author, factory: :ace
    association :target, factory: :team
    message { "That kind of defense keeps you in the game all night." }
  end
end
