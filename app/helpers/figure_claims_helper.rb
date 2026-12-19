module FigureClaimsHelper
  STATUS_LABELS = { "pending" => "Pending review", "approved" => "Published", "rejected" => "Rejected", "hidden" => "Withdrawn" }.freeze

  def figure_claim_status(claim_or_status)
    STATUS_LABELS.fetch(claim_or_status.is_a?(String) ? claim_or_status : claim_or_status.moderation_status)
  end

  def figure_claim_summary(claim)
    target = case claim
    when FigureBusinessRelationship then claim.business.name
    when FigurePracticeRelationship
               [ claim.protocol&.name, claim.practices.map(&:name).to_sentence.presence ].compact.join(" as ").presence || "No target yet"
    when AttributedStatement then truncate(claim.text, length: 80)
    end
    kind = claim.is_a?(AttributedStatement) ? claim.attribution_kind : claim.predicate
    [ claim.figure.name, kind.humanize, target ].join(" · ")
  end

  def claim_date_range(claim)
    return if claim.start_date.blank? && claim.end_date.blank?

    "#{claim.start_date.presence || 'Unknown start'} to #{claim.end_date.presence || 'unknown end'}"
  end

  PARTIAL_DATE_HINT = "YYYY, YYYY-MM or YYYY-MM-DD. Leave blank if unknown.".freeze
end
