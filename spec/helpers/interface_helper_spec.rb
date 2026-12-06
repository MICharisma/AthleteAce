require "rails_helper"

RSpec.describe InterfaceHelper, type: :helper do
  describe "#status_badge" do
    it "renders an accessible status badge with icon and label for every moderation status" do
      %w[pending approved rejected hidden].each do |status|
        fragment = Nokogiri::HTML.fragment helper.status_badge(status)
        badge = fragment.at_css("span.status-badge")
        expect(badge["data-status"]).to eq(status)
        expect(badge.at_css("svg.ace-icon[aria-hidden=true]")).to be_present
        expect(badge.text.strip).to eq(status.titleize)
      end
    end
  end

  describe "#selection_bar" do
    it "renders toggle, live count, and action buttons wired to bulk-selection" do
      html = helper.selection_bar(label: "Select all rows") do
        helper.button_tag "Approve selected", type: "submit", class: "tool-button", data: { bulk_selection_target: "submit" }
      end
      fragment = Nokogiri::HTML.fragment html
      expect(fragment.at_css(".selection-bar")).to be_present
      expect(fragment.at_css('input[type="checkbox"][data-bulk-selection-target="all"][data-action="change->bulk-selection#toggleAll"]')).to be_present
      expect(fragment.at_css("label.selection-bar-toggle").text.strip).to eq("Select all rows")
      expect(fragment.at_css('[data-bulk-selection-target="count"][aria-live="polite"]').text).to eq("0 selected")
      expect(fragment.at_css('.selection-bar-actions button[data-bulk-selection-target="submit"]')).to be_present
    end
  end

  describe "#inline_edit_panel" do
    it "renders closed by default and respects open: true" do
      closed = Nokogiri::HTML.fragment(helper.inline_edit_panel("Edit proposal") { helper.tag.p("Fields") }).at_css("details.inline-edit-panel")
      expect(closed["open"]).to be_nil
      expect(closed.at_css("summary").text).to eq("Edit proposal")
      expect(closed.at_css(".inline-edit-body p").text).to eq("Fields")

      opened = Nokogiri::HTML.fragment(helper.inline_edit_panel("Edit proposal", open: true) { helper.tag.p("Fields") }).at_css("details.inline-edit-panel")
      expect(opened["open"]).to be_present
    end
  end
end
