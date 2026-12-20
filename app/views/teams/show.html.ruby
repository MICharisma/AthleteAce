content_for :title, @team.name
concat filtered_breadcrumb_nav @filtered_breadcrumb if @filtered_breadcrumb.present?

output_buffer << TeamProfile.new(@team).render_in(self) do |profile|
  profile.masthead
  profile.render ResultsFrame.new do
    profile.tabs @tab

    case @tab
    when "wall"
      profile.wall do
        profile.shout_outs @posts, @pagy, @weekly_count, @wall_filter
        profile.most_shouted @most_shouted
      end
    when "roster"
      profile.roster @players, @pagy
    when "staff"
      profile.render StaffTenures::List.new(@staff_tenures)
    else
      profile.ratings
    end
  end
end
