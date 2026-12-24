class ProfilePage < ApplicationComponent
  register_value_helper :tier_lists_draggable_data
  register_value_helper :current_ace
  register_value_helper :selected_spectrums
  register_output_helper :entity_link

  private

  def profile_actions(record)
    render Engagements::RadialMenu.new(record: record, actor: current_ace)
    yield if block_given?
    render ShoutOuts::ShoutOutButton.new(target: record)
  end

  def profile_chips(records)
    div(class: "profile-chips") { records.each { |record| entity_link record } }
  end
end
