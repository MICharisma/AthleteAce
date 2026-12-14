class SideNavigation < Phlex::HTML
  def initialize(label:, tabs:, active:, pending:)
    @label, @tabs, @active, @pending = label, tabs, active, pending
  end

  def view_template
    render NitroKit::AppNavigation.new(id: "side-navigation", label: I18n.t("shell.navigation", side: @label)) do |nav|
      nav.body do
        @tabs.each do |label, icon, path|
          nav.item label, href: path, icon: icon, current: @active == label,
            badge: (pending_badge if label == "Queue"), html: { title: label }
        end
      end
    end
  end

  private

  def pending_badge
    @pending.to_s if @pending.positive?
  end
end
