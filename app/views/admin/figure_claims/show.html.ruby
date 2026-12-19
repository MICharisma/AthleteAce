content_for :title, figure_claim_summary(@claim)
kind = claim_kind(@claim)

output_buffer << Admin::ClaimPage.new(@claim, kind).render_in(self) do |page|
  page.overview
  page.actions @error
  page.render Admin::ClaimDetails.new(@claim)
  page.render Admin::ClaimEvidence.new(claim: @claim, kind: kind)
  page.render Admin::ClaimReview.new(claim: @claim, kind: kind, digest: @digest, problems: @problems)
  page.history @decisions
end
