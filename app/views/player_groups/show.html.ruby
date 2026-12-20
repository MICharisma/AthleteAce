content_for :title, @player_group.name

output_buffer << PlayerGroups::Show.new(@player_group, @pagy.count, @progress).render_in(self) do |group|
  group.heading
  group.practice
  group.render(ResultsFrame.new) { group.members @players, @pagy }
end
