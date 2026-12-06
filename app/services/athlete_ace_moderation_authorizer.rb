# frozen_string_literal: true

class AthleteAceModerationAuthorizer
  def self.can_review?(ace, _subject = nil)
    ace&.can_moderate?
  end

  def self.can_moderate?(ace, _subject = nil)
    ace&.can_moderate?
  end

  def self.can_resolve_escalation?(ace, _subject = nil)
    ace.present? && !ace.suspended? && ace.admin?
  end

  def self.owner_of(subject)
    return subject if subject.is_a?(Ace)

    subject.try(:created_by) || subject.try(:owner) || subject.try(:ace)
  end

  def self.trusted_creator?(ace, subject = nil)
    ace&.admin? && !subject.is_a?(ShoutOut)
  end

  def self.subject_label(subject)
    return subject.public_name if subject.is_a?(Ace)
    return "#{subject.achievement&.name} in #{subject.quest&.name}" if subject.is_a?(Highlight)

    subject.try(:name) || subject.try(:title) || subject.try(:notes)&.truncate(60) || "#{subject.class.name}##{subject.id}"
  end
end
