class RollCallGuide < Phlex::HTML
  def view_template
    div(class: "roll-guide", data: { controller: "round-guide", action: "turbo:before-cache@document->round-guide#reset" }) do
      render NitroKit::Button.new(I18n.t("roll_call.guide"), data: { action: "round-guide#open" },
        aria: { haspopup: "dialog", controls: "round-guide" })
      dialog(id: "round-guide", aria: { labelledby: "guide-title" }, data: { round_guide_target: "drawer" }) do
        div(class: "bare-drawer-panel") do
          div(class: "bare-drawer-handle-bar")
          header(class: "bare-drawer-header") do
            h2(id: "guide-title", class: "profile-section-title") { I18n.t("roll_call.guide") }
            render NitroKit::Button.new(I18n.t("roll_call.close"), data: { bare_close: "" })
          end
          div(class: "bare-drawer-body") do
            I18n.t("roll_call.tips").each do |title, tip|
              h3 { title.to_s }
              p { tip }
            end
          end
        end
      end
    end
  end
end
