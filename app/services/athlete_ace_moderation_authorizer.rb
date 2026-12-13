# frozen_string_literal: true

class AthleteAceModerationAuthorizer
  def self.owner_of(subject)
    return subject if subject.is_a?(Ace)
    return subject.wire_ace if subject.is_a?(AttributedStatement) && subject.wire_ace_id?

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
