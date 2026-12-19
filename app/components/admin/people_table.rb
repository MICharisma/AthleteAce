class Admin::PeopleTable < ApplicationComponent
  include Phlex::Rails::Helpers::TimeAgoInWords

  register_value_helper :l
  register_value_helper :number_to_currency

  def initialize(aces, muted:, warned:)
    @aces = aces
    @muted = muted
    @warned = warned
  end

  def view_template
    render Admin::DataTable.new("Ace", "Role", "Joined", "Last signed in", "Spent", "Status") do
      @aces.each do |ace|
        tr do
          td do
            link_to ace.public_name, admin_person_path(ace)
            p(class: "round-caption") { "#{ace.handle} · #{ace.email}" }
          end
          td { ace.role.titleize }
          td { l ace.created_at.to_date, format: :long }
          td { ace.current_sign_in_at ? time_ago_in_words(ace.current_sign_in_at) + " ago" : "Never recorded" }
          td { number_to_currency ace.spent_cents.to_i / 100.to_d }
          td { status ace }
        end
      end
    end
  end

  private

  def status(ace)
    return "Suspended" if ace.suspended?
    return "Muted" if @muted.include?(ace.id)
    return "Warned" if @warned.include?(ace.id)

    "Active"
  end
end
