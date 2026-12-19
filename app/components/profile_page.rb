class ProfilePage < ApplicationComponent
  register_value_helper :tier_lists_draggable_data
  register_value_helper :current_ace
  register_value_helper :selected_spectrums
  register_output_helper :rating_slider_container
  register_output_helper :engagements_radial_bar_for
  register_output_helper :entity_link

  private

  def write_shout_out(record)
    link_to "Write a shout-out draft", new_shout_out_draft_path(target_type: record.model_name.name, target_id: record.id), class: "tool-button"
  end

  def profile_chips(records)
    div(class: "profile-chips") { records.each { |record| entity_link record } }
  end
end
