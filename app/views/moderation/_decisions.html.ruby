output_buffer << Phlex::HTML.render_in(self) do |html|
  html.ol(class: "moderation-list") do
    decisions.each do |decision|
      html.li(class: "moderation-row") do
        html.div do
          html.p(class: "eyebrow") do
            concat decision.action.titleize
            html.plain " · "
            concat decision.subject_type
            html.plain " · revision "
            concat decision.revision
            html.plain " · "
            concat decision.from_status || "new"
            html.plain " → "
            concat decision.to_status
            concat " · audit record" if decision.action == "overturn" && decision.from_status == decision.to_status
          end
          html.p { decision.snapshot["name"] || decision.snapshot["target_name"] || "#{decision.subject_type} ##{decision.subject_id}" }
          if decision.supersedes_decision.present?
            html.p(class: "round-caption") do
              html.plain "Overturns "
              concat decision.supersedes_decision.action
              html.plain " decision ("
              concat decision.supersedes_decision.from_status || "new"
              html.plain " → "
              concat decision.supersedes_decision.to_status
              html.plain ") by "
              concat decision.supersedes_decision.actor ? ace_identity(decision.supersedes_decision.actor) : "System or deleted account"
              html.plain " · "
              concat l(decision.supersedes_decision.created_at, format: :long)
            end
          end
          html.p { decision.internal_reason }
          html.p(class: "round-caption") do
            concat decision.actor ? ace_identity(decision.actor) : "System or deleted account"
            html.plain " · "
            concat l(decision.created_at, format: :long)
          end
        end
      end
    end
  end
end
