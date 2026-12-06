# frozen_string_literal: true

seed "base"

seed_value = (ENV["SCENARIO_SEED"].presence || AthleteAce::Lab::Corpus::DEFAULT_SEED).to_i
corpus = AthleteAce::Lab::Corpus.new(seed: seed_value)

approve = ->(record, reason: "Verified during Oaken happy_path mechanization.") do
  return record if record.moderation_status == "approved"

  MixingBoard::Review.call(
    record: record,
    actor: aces.steward,
    action: "approve",
    revision: record.moderation_revision,
    status: record.moderation_status,
    internal_reason: reason
  )
  record.reload
end

players_pool = Player.order(:id).limit(12).to_a
teams_pool = Team.order(:id).limit(6).to_a
fans = [ aces.fan_alpha, aces.fan_beta, aces.fan_gamma ]

section :happy_path_spectrums_and_ratings do
  created_spectrums = Array.new(4) do |index|
    spec = corpus.spectrum_spec(index)
    spectrum = Spectrum.find_by(name: spec[:name]) ||
      spectrums.create(
        name: spec[:name],
        description: spec[:description],
        low_label: spec[:low_label],
        high_label: spec[:high_label],
        moderation_status: "pending",
        created_by: fans[index % fans.length]
      )
    approve.call(spectrum)
  end

  created_spectrums.each_with_index do |spectrum, index|
    author = fans[index % fans.length]
    target = players_pool[index % players_pool.length]
    Rating.find_by(ace: author, spectrum: spectrum, rated: target, archived: false) ||
      ratings.create(
        ace: author,
        spectrum: spectrum,
        rated: target,
        value: corpus.rating_value,
        notes: corpus.rating_note
      )
  end
end

section :happy_path_quests_and_highlights do
  3.times do |index|
    author = fans[index % fans.length]
    title = "#{corpus.quest_title(offset: index * 2)} (#{seed_value}-#{index + 1})"
    quest = Quest.find_by(name: title) ||
      quests.create(
        name: title,
        description: corpus.quest_description,
        moderation_status: "pending",
        created_by: author
      )
    approve.call(quest)

    3.times do |slot|
      target = slot.zero? ? teams_pool[(index + slot) % teams_pool.length] : players_pool[(index * 2 + slot) % players_pool.length]
      achievement_name = "#{corpus.achievement_title(target.name)} (#{seed_value}-#{index + 1}-#{slot + 1})"
      achievement = Achievement.find_by(name: achievement_name) ||
        achievements.create(
          name: achievement_name,
          description: corpus.quest_description,
          target: target,
          moderation_status: "pending",
          created_by: author
        )
      approve.call(achievement)

      next if Highlight.exists?(quest: quest, achievement: achievement)

      highlight = highlights.create(
        quest: quest,
        achievement: achievement,
        position: slot + 1,
        required: slot < 2,
        moderation_status: "pending",
        created_by: author
      )
      approve.call(highlight)
    end
  end
end

section :happy_path_shout_outs_and_receipts do
  fans.each_with_index do |author, index|
    account = CreditAccount.for(author)
    top_up_cents = 2500
    top_up_key = "lab-happy-topup-#{seed_value}-#{index}"
    purchase = StripePurchase.find_by(ace: author, request_key: top_up_key) ||
      StripePurchase.create!(ace: author, amount_cents: top_up_cents, request_key: top_up_key)

    unless purchase.status == "paid"
      purchase.fulfill!(
        "id" => "cs_lab_happy_#{seed_value}_#{index}",
        "mode" => "payment",
        "payment_status" => "paid",
        "currency" => "usd",
        "amount_total" => purchase.amount_cents,
        "client_reference_id" => "athleteace:#{purchase.id}",
        "metadata" => { "ace_id" => author.id.to_s },
        "payment_intent" => "pi_lab_happy_#{seed_value}_#{index}"
      )
    end

    target = index.even? ? players_pool[index % players_pool.length] : teams_pool[index % teams_pool.length]
    bid_cents = corpus.bid_cents
    if account.reload.available_cents < bid_cents
      account.apply!(source: author, kind: "lab_credit_#{seed_value}_#{index}", available_delta: bid_cents)
    end
    draft = author.shout_out_drafts.create!(target: target, message: corpus.shout_out_message(target.name))
    shout_out = ShoutOutSubmission.call(draft: draft, revision: 0, bid_cents: bid_cents, payment_method: "credit")
    approve.call(shout_out)
  end
end

section :happy_path_playbooks do
  2.times do |index|
    author = fans[index % fans.length]
    playbook_title = corpus.playbook_title(index)
    next if TierLists::List.exists?(name: playbook_title, owner: author)

    TierLists::List.create!(
      name: playbook_title,
      description: corpus.playbook_description,
      owner: author,
      privacy: :published
    )
  end
end
