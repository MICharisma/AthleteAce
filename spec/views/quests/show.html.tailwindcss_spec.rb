require 'rails_helper'

RSpec.describe "quests/show", type: :view do
  before(:each) do
    # View specs render without the controller's helpers.
    view.define_singleton_method(:can_manage?) { |_record| false }
    view.define_singleton_method(:results_frame_id) { "quest-overview" }
    view.define_singleton_method(:turbo_frame_request?) { false }
    assign(:quest, Quest.create!(
      name: "Name",
      description: "MyText"
    ))
  end

  it "renders attributes in <p>" do
    render
    expect(rendered).to have_css("turbo-frame#quest-overview .quest-detail")
    expect(rendered).to match(/Name/)
    expect(rendered).to match(/MyText/)
  end
end
