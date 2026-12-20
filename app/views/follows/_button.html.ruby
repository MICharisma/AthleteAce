output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(id: dom_id(record, :follow)) do
    if current_ace
      follow = local_assigns.fetch(:following) { current_ace.follows.find_by(followable: record) }
      if follow
        page = local_assigns[:following_page]
        concat button_to "Following", follow_path(follow, following_page: page), method: :delete, class: "tool-button",
          form: (page ? { data: { turbo_frame: results_frame_id, turbo_action: "replace" } } : {}),
          aria: { label: "Unfollow #{record.name}", pressed: true }
      else
        concat button_to "Follow", follows_path, params: { followable_type: record.class.name, followable_id: record.id }, class: "tool-button", aria: { label: "Follow #{record.name}", pressed: "false" }
      end
    else
      concat link_to "Sign in to follow", new_ace_session_path, class: "tool-button"
    end
  end
end
