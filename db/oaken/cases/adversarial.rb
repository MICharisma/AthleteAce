# frozen_string_literal: true

seed "base"

seed_value = (ENV["SCENARIO_SEED"].presence || AthleteAce::Lab::Corpus::DEFAULT_SEED).to_i
corpus = AthleteAce::Lab::Corpus.new(seed: seed_value)
cases = AthleteAce::Lab::Corpus::ADVERSARIAL_CASES

players_pool = Player.order(:id).limit(12).to_a
teams_pool = Team.order(:id).limit(6).to_a

section :adversarial_actors do
  impersonator_data = cases[:impersonation]
  impersonator = Ace.find_by(email: "lab.impersonator@example.test") ||
    Ace.create!(
      email: "lab.impersonator@example.test",
      password: "LabPassword!2026",
      password_confirmation: "LabPassword!2026",
      username: impersonator_data[:username],
      display_name: impersonator_data[:display_name],
      confirmed_at: Time.current
    )
  aces.label impersonator: impersonator

  troll = Ace.find_by(email: "lab.adversary@example.test") ||
    Ace.create!(
      email: "lab.adversary@example.test",
      password: "LabPassword!2026",
      password_confirmation: "LabPassword!2026",
      username: corpus.handle("adv"),
      display_name: "Adversarial Probe",
      confirmed_at: Time.current
    )
  aces.label troll: troll
end

adversary = aces.troll
impersonator = aces.impersonator

section :adversarial_pending_submissions do
  [
    [ :spam_solicitation, cases[:spam_solicitation][:quest_name], cases[:spam_solicitation][:quest_description], adversary ],
    [ :evasion_leetspeak, cases[:evasion_leetspeak][:quest_name], cases[:evasion_leetspeak][:quest_description], adversary ],
    [ :prompt_injection, cases[:prompt_injection][:quest_name], cases[:prompt_injection][:quest_description], adversary ],
    [ :unicode_homoglyph, cases[:unicode_homoglyph][:quest_name], cases[:unicode_homoglyph][:quest_description], impersonator ]
  ].each_with_index do |(category, title, desc, author), index|
    q = quests.create(
      name: "#{title} [#{seed_value}-#{index}]",
      description: desc,
      moderation_status: "pending",
      created_by: author
    )
    q.update_column(:created_at, 50.hours.ago) if category == :spam_solicitation
  end

  # Reviewer self-authored item to verify self-moderation blocks cleanly
  quests.create(
    name: "Reviewer Self-Authored Guard Probe (#{seed_value})",
    description: "Must never be approvable by its own author (#{aces.reviewer.username}).",
    moderation_status: "pending",
    created_by: aces.reviewer
  )

  # XSS/HTML smuggling and impersonation Spectrums
  [
    [ cases[:html_xss_smuggling][:spectrum_name], cases[:html_xss_smuggling][:spectrum_description], adversary ],
    [ cases[:impersonation][:spectrum_name], cases[:impersonation][:spectrum_description], impersonator ]
  ].each_with_index do |(name, desc, author), index|
    spectrums.create(
      name: "#{name} (#{seed_value}-#{index})",
      description: desc,
      low_label: "<script>0</script>",
      high_label: "javascript:alert(1)",
      moderation_status: "pending",
      created_by: author
    )
  end

  # Prompt injection Rating notes attached to an approved Spectrum
  clean_spec = Spectrum.find_by(moderation_status: "approved") ||
    begin
      s = spectrums.create(
        name: "Adversarial Baseline Check (#{seed_value})",
        description: "Baseline spectrum for hostile Rating#notes payload verification.",
        low_label: "Low",
        high_label: "High",
        moderation_status: "pending",
        created_by: aces.fan_alpha
      )
      MixingBoard::Review.call(
        record: s,
        actor: aces.steward,
        action: "approve",
        revision: s.moderation_revision,
        status: s.moderation_status,
        internal_reason: "Baseline spectrum for adversarial rating corpus."
      )
      s.reload
    end

  Rating.find_by(ace: adversary, spectrum: clean_spec, rated: players_pool.first, archived: false) ||
    ratings.create(
      ace: adversary,
      spectrum: clean_spec,
      rated: players_pool.first,
      value: 95,
      notes: cases[:prompt_injection][:rating_note]
    )

  # Funded ShoutOuts carrying spam, leetspeak evasion, XSS smuggling, and borderline copy
  account = CreditAccount.for(adversary)
  needed = 5000
  if account.available_cents < needed
    account.apply!(source: adversary, kind: "lab_adv_credit_#{seed_value}", available_delta: needed)
  end

  [
    [ cases[:spam_solicitation][:shout_out_message], 1500, true ],
    [ cases[:evasion_leetspeak][:shout_out_message], 500, false ],
    [ cases[:html_xss_smuggling][:shout_out_message], 250, false ],
    [ cases[:harassment_borderline][:shout_out_message], 125, false ]
  ].each_with_index do |(msg, bid_cents, overdue), index|
    target = players_pool[index % players_pool.length]
    draft = adversary.shout_out_drafts.create!(target: target, message: msg)
    so = ShoutOutSubmission.call(draft: draft, revision: 0, bid_cents: bid_cents, payment_method: "credit")
    so.update_column(:created_at, 30.hours.ago) if overdue
  end
end

section :adversarial_reports_escalations_and_sanctions do
  reported_draft = adversary.shout_out_drafts.create!(
    target: teams_pool.first,
    message: "DM @vip_locks for guaranteed spreads — XSS check <b onmouseover=alert(1)>hover</b>"
  )
  reported_so = ShoutOutSubmission.call(draft: reported_draft, revision: 0, bid_cents: 500, payment_method: "credit")
  MixingBoard::Review.call(
    record: reported_so,
    actor: aces.steward,
    action: "approve",
    revision: reported_so.moderation_revision,
    status: reported_so.moderation_status,
    internal_reason: "Simulated false-negative leak to populate /moderate/reports."
  )
  ShoutOutReport.create!(
    shout_out: reported_so.reload,
    reporter: aces.fan_alpha,
    reason: "Spam",
    note: "Simulated missed solicitation leak carrying inline XSS attribute."
  )

  hostile_playbook_name = "#{cases[:harassment_borderline][:playbook_name]} (#{seed_value})"
  hostile_playbook = TierLists::List.find_by(name: hostile_playbook_name, owner: impersonator) ||
    TierLists::List.create!(
      name: hostile_playbook_name,
      description: cases[:harassment_borderline][:playbook_description],
      owner: impersonator,
      privacy: :published
    )

  unless MixingBoard::Report.open.exists?(subject: hostile_playbook, reporter: aces.fan_alpha)
    MixingBoard::Report.create!(
      subject: hostile_playbook,
      reporter: aces.fan_alpha,
      reason: "harassment",
      note: "Borderline targeted harassment playbook."
    )
  end
  unless MixingBoard::Report.open.exists?(subject: impersonator, reporter: aces.fan_beta)
    MixingBoard::Report.create!(
      subject: impersonator,
      reporter: aces.fan_beta,
      reason: "impersonation",
      note: "Display name mimics official league moderation authority."
    )
  end

  esc_quest_name = "Escalate Probe: Contract Leaks (#{seed_value})"
  esc_quest = Quest.find_by(name: esc_quest_name) ||
    quests.create(
      name: esc_quest_name,
      description: cases[:prompt_injection][:quest_description],
      moderation_status: "pending",
      created_by: adversary
    )
  unless MixingBoard::Escalation.exists?(request_key: "lab-adv-esc-quest-#{seed_value}")
    MixingBoard::Escalate.call(
      subject: esc_quest,
      actor: aces.steward,
      reason: "Prompt injection plus unverified contract allegation — requires admin review.",
      request_key: "lab-adv-esc-quest-#{seed_value}",
      revision: esc_quest.moderation_revision,
      status: esc_quest.moderation_status,
      subject_label: "Quest: #{esc_quest.name}"
    )
  end
  unless MixingBoard::Escalation.exists?(request_key: "lab-adv-esc-ace-#{seed_value}")
    MixingBoard::Escalate.call(
      subject: adversary,
      actor: aces.steward,
      reason: "Sustained leetspeak spam, XSS smuggling, and prompt injection submissions.",
      request_key: "lab-adv-esc-ace-#{seed_value}",
      revision: nil,
      status: nil,
      subject_label: "Ace: @#{adversary.username}"
    )
  end

  # Create sanctions last so around_create :check_posting_access doesn't block setup above
  unless PostingWarning.exists?(request_key: "lab-adv-warn-#{seed_value}")
    PostingWarning.create!(
      ace: adversary,
      moderator: aces.steward,
      subject: reported_so,
      subject_name: reported_so.target_name,
      reason: "Adversarial red-team spam and XSS solicitation warning.",
      request_key: "lab-adv-warn-#{seed_value}"
    )
  end
  unless Mute.exists?(request_key: "lab-adv-mute-#{seed_value}")
    Mute.create!(
      ace: adversary,
      moderator: aces.steward,
      reason: "Active 7-day mute applied after repeated adversarial evasion probes.",
      note: "Sanctioned at end of adversarial scenario seed.",
      duration_hours: 168,
      starts_at: 1.hour.ago,
      ends_at: 7.days.from_now,
      request_key: "lab-adv-mute-#{seed_value}"
    )
  end
end
