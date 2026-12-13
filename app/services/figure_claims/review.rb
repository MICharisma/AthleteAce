module FigureClaims
  # Trusted admin publication for phase one: an active admin publishes the
  # exact revision they previewed, or rejects, withdraws or reopens a claim.
  # Wire statements always require a different reviewer.
  class Review
    class Conflict < StandardError; end
    class Forbidden < StandardError; end

    TRANSITIONS = {
      "publish" => [ %w[pending], "approved", "approve", "clean_approve" ],
      "reject" => [ %w[pending], "rejected", "reject", "reject_policy" ],
      "withdraw" => [ %w[approved], "hidden", "hide", "hide_policy" ],
      "reopen" => [ %w[rejected hidden], "pending", "reopen", "reopen_for_review" ]
    }.freeze

    def self.call(claim:, actor:, action:, revision:, status:, digest: nil, reason: nil)
      raise Forbidden, "Only an active admin can review Figure claims." unless actor&.may?(:review_claims) && !actor.suspended?
      allowed, destination, decision, disposition = TRANSITIONS.fetch(action) { raise ArgumentError, "Unknown review action." }
      raise ArgumentError, "Give a reason for this decision." if %w[reject withdraw].include?(action) && reason.blank?
      raise ArgumentError, "The reason is too long." if reason.to_s.length > 2000

      claim.with_lock do
        if claim.is_a?(AttributedStatement) && claim.proposed_by_wire_of?(actor)
          raise Forbidden, "Another admin must review your Wire’s statement."
        end
        if claim.moderation_revision != revision.to_i || claim.moderation_status != status
          raise Conflict, "This claim changed or was already decided. Reload before reviewing."
        end
        raise Conflict, "This action does not apply to the current status." unless allowed.include?(claim.moderation_status)
        if action == "publish"
          raise Conflict, "The claim or its evidence changed since your preview. Reload before publishing." if digest != claim.review_digest
          problems = claim.publication_problems
          raise Conflict, problems.to_sentence if problems.any?
        end
        previous = claim.moderation_status
        claim.update_columns moderation_status: destination, updated_at: Time.current
        claim.moderation_decisions.create! actor: actor, actor_kind: "human", decision_mode: "human",
          action: decision, disposition: disposition, severity: %w[reject hide].include?(decision) ? "medium" : "none",
          from_status: previous, to_status: destination,
          revision: claim.moderation_revision,
          internal_reason: reason.presence || (action == "publish" ? "Trusted admin publication" : nil),
          snapshot: claim.review_snapshot, created_at: Time.current
        if claim.is_a?(AttributedStatement) && claim.wire_id? && %w[publish reject].include?(action)
          InEarMonitor::Outbox.record(claim.wire_ace, "catalog_submission_reviewed",
            { wire_id: claim.wire_id, statement_code: claim.entity_code, revision: claim.moderation_revision,
              status: action == "publish" ? "applied" : "rejected" })
        end
      end
      claim
    end
  end
end
