class ShoutOutSubmission
  def self.call(draft:, revision:, bid_cents:, payment_method:)
    reserve = ShoutOuts.funding_adapter.call.reserve_bid?(payment_method, bid_cents)
    draft.with_lock(requires_new: true) do
      raise ArgumentError, "This draft changed. Reload it before submitting." unless draft.lock_version == revision
      existing = draft.shout_outs.find_by(draft_revision: revision)
      if existing
        unless existing.bid_cents == bid_cents && existing.payment_method == payment_method
          raise ArgumentError, "This draft version was already submitted. Edit and save a new version to change its bid."
        end
        return existing
      end
      raise ActiveRecord::RecordInvalid, draft unless draft.valid?
      post = draft.shout_outs.create!(created_by: draft.author, targets: draft.targets,
        message: draft.message, blast: draft.blast, boom: draft.boom, draft_revision: revision,
        bid_cents: bid_cents, payment_method: payment_method)
      ShoutOuts.track "shout_out_submitted", draft.author, **post.funding_event_properties
      post.reserve_credit! if reserve
      post
    end
  end
end
