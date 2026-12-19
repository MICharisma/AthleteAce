output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "People"
  html.div(class: "moderation-page people-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin" }
        html.h1(class: "page-title") { "People" }
        html.p { @counts.map { |name, count| %w[aces admins moderators].include?(name) ? pluralize(count, name.singularize) : "#{number_with_delimiter(count)} #{name}" }.join(" · ") }
      end
    end
    concat(form_with url: admin_people_path, method: :get, class: "people-filters" do |form|
      html.div do
        concat form.label :q, "Search aces"
        concat form.search_field :q, value: @directory.query, maxlength: 80, placeholder: "Name, handle or email", class: "account-input"
      end
      html.div do
        concat form.label :role, "Role"
        concat form.select :role, options_for_select([["All roles", ""], ["Fan", "fan"], ["Moderator", "moderator"], ["Admin", "admin"]], @directory.role), {}, class: "account-input"
      end
      html.div do
        concat form.label :status, "Status"
        concat form.select :status, options_for_select([["All statuses", ""], ["Active", "active"], ["Warned", "warned"], ["Muted", "muted"], ["Suspended", "suspended"]], @directory.status), {}, class: "account-input"
      end
      html.div do
        concat form.label :joined_from, "Joined from"
        concat form.date_field :joined_from, value: @directory.joined_from, class: "account-input"
      end
      html.div do
        concat form.label :joined_to, "Joined through"
        concat form.date_field :joined_to, value: @directory.joined_to, class: "account-input"
      end
      html.div(class: "page-actions") do
        concat form.submit "Filter people", class: "tool-button"
        concat link_to "Clear", admin_people_path, class: "tool-link"
      end
    end)
    html.p(class: "round-caption") do
      concat pluralize @pagy.count, "matching ace"
      html.plain " · Newest joined first · Spent is credit captured minus credit refunds."
    end
    html.div(class: "data-table") do
      html.table do
        html.thead do
          html.tr do
            html.th { "Ace" }
            html.th { "Role" }
            html.th { "Joined" }
            html.th { "Last signed in" }
            html.th { "Spent" }
            html.th { "Status" }
          end
        end
        html.tbody do
          @aces.each do |ace|
            html.tr do
              html.td do
                concat link_to ace.public_name, admin_person_path(ace)
                html.p(class: "round-caption") do
                  concat ace.handle
                  html.plain " · "
                  concat ace.email
                end
              end
              html.td { ace.role.titleize }
              html.td { l ace.created_at.to_date, format: :long }
              html.td { ace.current_sign_in_at ? time_ago_in_words(ace.current_sign_in_at) + " ago" : "Never recorded" }
              html.td { number_to_currency ace.spent_cents.to_i / 100.to_d }
              html.td { ace.suspended? ? "Suspended" : @muted_ids.include?(ace.id) ? "Muted" : @warned_ids.include?(ace.id) ? "Warned" : "Active" }
            end
          end
        end
      end
    end
    if @aces.empty?
      html.section(class: "round-panel") do
        html.h2 { "No matching aces." }
        html.p { "Try another name or change the filters." }
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
