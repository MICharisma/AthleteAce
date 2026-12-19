content_for :title, @figure.display_name

output_buffer << FigureConnections::Profile.render_in(self) do |profile|
  profile.heading @figure
  profile.render StaffTenures::List.new(@staff_tenures) if @staff_tenures.any?
  profile.claims "businesses", "Businesses", @business_ties
  profile.claims "practices", "Practices", @practice_ties
  profile.claims "values", "Values and wisdom", @statements
end
