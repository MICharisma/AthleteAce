# frozen_string_literal: true

class Admin::CorrectionList < ApplicationComponent
  register_value_helper :l

  def initialize(edits, compact: false)
    @edits = edits
    @compact = compact
  end

  def view_template
    render AccountHistory.new(@edits) do |edit|
      label = @compact ? "Edit ##{edit.id}" : "#{edit.record_name} · Edit ##{edit.id}"
      link_to label, admin_catalog_edit_path(edit)
      attribution = "#{edit.actor_name} · #{l edit.created_at, format: :long}"
      if @compact
        plain " · #{attribution}"
      else
        p { "#{attribution} · #{edit.after_values.keys.map(&:humanize).join(', ')}" }
      end
      p { edit.reason.presence || "Reason not supplied" }
    end
  end
end
