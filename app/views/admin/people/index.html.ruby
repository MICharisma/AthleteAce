content_for :title, "People"

output_buffer << Admin::DirectoryPage.new(@directory).render_in(self) do |page|
  page.heading "People" do
    page.p { @counts.map { |name, count| %w[aces admins moderators].include?(name) ? pluralize(count, name.singularize) : "#{number_with_delimiter(count)} #{name}" }.join(" · ") }
  end

  page.render ResultsFrame.new do
    page.filters admin_people_path, submit: "Filter people" do |filters|
      filters.search "Search aces", placeholder: "Name, handle or email"
      filters.choices :role, "Role", [["All roles", ""], ["Fan", "fan"], ["Moderator", "moderator"], ["Admin", "admin"]]
      filters.choices :status, "Status", [["All statuses", ""], ["Active", "active"], ["Warned", "warned"], ["Muted", "muted"], ["Suspended", "suspended"]]
      filters.date_field :joined_from, "Joined from"
      filters.date_field :joined_to, "Joined through"
    end

    page.results @aces, @pagy, "ace", "Newest joined first · Spent is credit captured minus credit refunds." do
      page.render Admin::PeopleTable.new(@aces, muted: @muted_ids, warned: @warned_ids)
    end
  end
end
