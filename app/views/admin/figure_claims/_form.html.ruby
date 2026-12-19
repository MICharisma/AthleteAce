kind = params[:kind]
output_buffer << Admin::FigureClaimForm.new(claim: @claim, kind: kind, error: @error).render_in(self) do |form|
  form.identity @figure_code
  case kind
  when "business" then form.business @businesses
  when "practice" then form.practice @protocols, @practices, params.dig(:claim, :practice_ids)
  when "statement" then form.statement @topics, @practice_claims, @staff_tenures
  end
  form.dates unless kind == "statement"
end
