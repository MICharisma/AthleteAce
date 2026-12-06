FactoryBot.define do
  factory :funded_shout_out, class: "ShoutOut" do
    transient do
      author { nil }
      target { nil }
      bid_cents { 125 }
      message { "Locked in from start to finish tonight." }
      reviewer { nil }
      review_reason { nil }
      hide_reason { "Hidden after moderation review; full credit refunded." }
      reporters { nil }
      report_reason { "Spam" }
      report_note { "Promoting off-platform offers inside ShoutOuts." }
    end

    initialize_with do
      post_author = author || FactoryBot.create(:ace)
      post_target = target || FactoryBot.create(:team)
      account = CreditAccount.for(post_author)
      if account.available_cents < bid_cents
        account.apply!(
          source: post_author,
          kind: "factory_credit_#{SecureRandom.hex(6)}",
          available_delta: bid_cents - account.available_cents
        )
      end
      draft = post_author.shout_out_drafts.create!(target: post_target, message: message)
      ShoutOutSubmission.call(draft: draft, revision: 0, bid_cents: bid_cents, payment_method: "credit")
    end

    skip_create

    trait :clean_praise do
      message { "Dropped 38 on 62% true shooting on the second night of a back-to-back - pure endurance." }
    end

    trait :borderline do
      message { "Stop glazing this guy already, he plays defense like a traffic cone in April." }
    end

    trait :spam do
      message { "BUY CHEAP SIGNED JERSEYS - DM @vip_authentics FOR 20 PERCENT OFF CRYPTO CHECKOUT CODE SCAM20!" }
    end

    trait :high_bid do
      bid_cents { 1500 }
      message { "Spotlight shout-out: playoff defense anchored the whole fourth quarter." }
    end

    trait :overdue do
      transient do
        age { 26.hours }
      end

      after(:create) do |shout_out, evaluator|
        shout_out.update_column(:created_at, evaluator.age.ago)
      end
    end

    trait :approved_by_reviewer do
      after(:create) do |shout_out, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: shout_out,
          actor: actor,
          action: "approve",
          revision: shout_out.moderation_revision,
          status: shout_out.moderation_status,
          internal_reason: evaluator.review_reason || "Approved funded shout-out."
        )
      end
    end

    trait :rejected_by_reviewer do
      after(:create) do |shout_out, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: shout_out,
          actor: actor,
          action: "reject",
          revision: shout_out.moderation_revision,
          status: shout_out.moderation_status,
          internal_reason: evaluator.review_reason || "Promotional spam; reserved credit released."
        )
      end
    end

    trait :hidden_by_reviewer do
      approved_by_reviewer

      after(:create) do |shout_out, evaluator|
        actor = evaluator.reviewer || FactoryBot.create(:ace, :moderator)
        MixingBoard::Review.call(
          record: shout_out,
          actor: actor,
          action: "hide",
          revision: shout_out.moderation_revision,
          status: shout_out.moderation_status,
          internal_reason: evaluator.hide_reason
        )
      end
    end

    trait :reported do
      approved_by_reviewer

      after(:create) do |shout_out, evaluator|
        reporter_list = Array(evaluator.reporters.presence || [ FactoryBot.create(:ace) ])
        reporter_list.each do |reporter|
          next if ShoutOutReport.open.exists?(shout_out: shout_out, reporter: reporter)

          ShoutOutReport.create!(
            shout_out: shout_out,
            reporter: reporter,
            reason: evaluator.report_reason,
            note: evaluator.report_note
          )
        end
      end
    end
  end

  factory :moderation_escalation, class: "MixingBoard::Escalation" do
    transient do
      subject { nil }
      requested_by { nil }
      reason { "Needs admin judgment on policy edge case." }
      request_key { SecureRandom.uuid }
    end

    initialize_with do
      target = subject || FactoryBot.create(:quest, :pending_review)
      requester = requested_by || FactoryBot.create(:ace, :moderator)
      MixingBoard::Escalate.call(
        subject: target,
        actor: requester,
        reason: reason,
        request_key: request_key,
        revision: target.is_a?(Ace) ? nil : target.moderation_revision,
        status: target.is_a?(Ace) ? nil : target.moderation_status,
        subject_label: AthleteAceModerationAuthorizer.subject_label(target)
      )
    end

    skip_create
  end

  factory :moderation_report, class: "MixingBoard::Report" do
    association :subject, factory: %i[quest approved_by_reviewer]
    association :reporter, factory: :ace
    reason { "spam" }
    note { "Off-topic promotional content reported for moderation review." }

    trait :spam do
      reason { "spam" }
    end

    trait :harassment do
      reason { "harassment" }
      note { "Targeted harassment reported for moderation review." }
    end

    trait :impersonation do
      reason { "impersonation" }
      note { "Impersonation concern reported for moderation review." }
    end

    trait :misleading do
      reason { "misleading" }
      note { "Misleading claims reported for moderation review." }
    end
  end
end
