output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(class: "posting-action-forms") do
    html.details(class: "round-panel") do
      html.summary(class: "profile-section-title") { "Warn" }
      concat(form_with url: ace_profile_posting_actions_path(@ace), scope: :posting_action, class: "posting-action-form" do |form|
        concat hidden_field_tag :kind, "warn"
        concat form.hidden_field :request_key, value: SecureRandom.uuid
        concat form.label :reason, "Warning reason", for: "warning-reason"
        concat form.text_area :reason, id: "warning-reason", required: true, maxlength: 2000, class: "account-input"
        concat form.label :related_item, "Related submission", for: "warning-related"
        concat form.select :related_item, @submissions.map { |record| [moderation_item_name(record), "#{record.class.name}:#{record.id}"] }, { include_blank: "No related submission" }, id: "warning-related", class: "account-input"
        html.p(class: "round-caption") { "The ace can see this warning reason. It does not hide content." }
        concat form.submit "Record warning", class: "tool-button"
      end)
    end
    if @active_mute
      html.details(class: "round-panel") do
        html.summary(class: "profile-section-title") { "End mute early" }
        concat(form_with url: ace_profile_posting_actions_path(@ace), scope: :posting_action, class: "posting-action-form" do |form|
          concat hidden_field_tag :kind, "end_mute"
          concat form.hidden_field :mute_id, value: @active_mute.id
          concat form.label :reason, "Reason for ending mute", for: "end-mute-reason"
          concat form.text_area :reason, id: "end-mute-reason", required: true, maxlength: 2000, class: "account-input"
          html.p(class: "round-caption") { "The ace can see this reason. The original mute remains in history." }
          concat form.submit "End mute", class: "tool-button"
        end)
      end
    else
      html.details(class: "round-panel") do
        html.summary(class: "profile-section-title") { "Mute from posting" }
        html.p { "They can still play and read. New shout-outs and proposals are blocked until the mute ends." }
        concat(form_with url: ace_profile_posting_actions_path(@ace), scope: :posting_action, class: "posting-action-form" do |form|
          concat hidden_field_tag :kind, "mute"
          concat form.hidden_field :request_key, value: SecureRandom.uuid
          concat form.label :duration_hours, "Duration"
          concat form.select :duration_hours, Mute::DURATIONS, { selected: 168 }, class: "account-input"
          concat form.label :reason, "Mute reason", for: "mute-reason"
          concat form.text_area :reason, id: "mute-reason", required: true, maxlength: 2000, class: "account-input"
          concat form.label :note, "Private note for moderators"
          concat form.text_area :note, maxlength: 2000, class: "account-input"
          concat form.label :hide_post_id, "Hide their live shout-out that was reported"
          concat form.select :hide_post_id, @reported_posts.map { |post| ["#{post.target_name}: #{post.message}", post.id] }, { include_blank: "Do not hide a post" }, class: "account-input"
          html.p(class: "round-caption") { "Hiding returns the full bid as wallet credit. Mute and hide succeed together." }
          concat form.submit "Mute from posting", class: "tool-button"
        end)
      end
    end
    html.details(class: "round-panel") do
      html.summary(class: "profile-section-title") { "Add moderator note" }
      concat(form_with url: ace_profile_posting_actions_path(@ace), scope: :posting_action, class: "posting-action-form" do |form|
        concat hidden_field_tag :kind, "note"
        concat form.hidden_field :request_key, value: SecureRandom.uuid
        concat form.label :body, "Internal note"
        concat form.text_area :body, required: true, maxlength: 2000, class: "account-input"
        html.p(class: "round-caption") { "Reviewers can read this note. It stays private from this ace, including if they are a reviewer." }
        concat form.submit "Save moderator note", class: "tool-button"
      end)
    end
  end
end
