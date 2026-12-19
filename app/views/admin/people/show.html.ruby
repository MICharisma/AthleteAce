content_for :title, @ace.public_name

output_buffer << Admin::PersonPage.new(@ace).render_in(self) do |page|
  page.identity
  page.account submissions: @submission_count, spent_cents: @spent_cents, warnings: @warning_count, mute: @active_mute
  page.wallet @credit_grants
  page.manage_access current_ace
  page.action_history @actions, @actions_pagy
  page.sign_ins @events, @events_pagy
end
