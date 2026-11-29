class AddBlastAndBoomToShoutOuts < ActiveRecord::Migration[8.1]
  BLASTS = %w[plain varsity chrome neon jumbotron comic].freeze
  BOOMS = %w[still sheen beam haze].freeze

  def change
    %i[shout_out_drafts shout_outs].each do |table|
      add_column table, :blast, :string, null: false, default: "plain"
      add_column table, :boom, :string, null: false, default: "still"
      add_check_constraint table, "blast IN (#{BLASTS.map { |name| "'#{name}'" }.join(", ")})", name: "#{table}_supported_blast"
      add_check_constraint table, "boom IN (#{BOOMS.map { |name| "'#{name}'" }.join(", ")})", name: "#{table}_supported_boom"
    end
  end
end
