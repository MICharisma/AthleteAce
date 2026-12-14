class UgcResetService
  CORE_MODELS = [
    Country, State, City, Stadium,
    Sport, League, Conference, Division, Team, Player,
    JerseyNumberAssignment, PlayerGroup, PlayerGroupMembership, Figure, StaffTenure,
    Business, FigureBusinessRelationship, Practice, Protocol, FigurePracticeRelationship, PracticeConnection,
    Topic, AttributedStatement, Attestation,
    Logo, Uniform, UniformPiece, UniformCampaign, AssetRepresentation,
    
    Organization, OrganizationAffiliation, Membership, Position,
    
    Year, Season, Campaign, Contest, Contestant, ContestGame, TitleAward,
    
    Contract, Activation, Transaction, TransactionPlayer, Stint, Roster, RosterEntry, Appearance, PositionAssignment,
    
    Federation
  ].freeze

  UGC_MODELS = [
    Ace,
    Spectrum,
    Rating,
    Quest,
    Achievement,
    Highlight,
    Goal,
    GameAttempt
  ].freeze

  DEPENDENT_UGC_MODELS = [Highlight, Achievement, Rating, GameAttempt].freeze

  MODES = %w[clear].freeze

  def initialize(mode: "clear")
    @mode = mode.to_s
    raise ArgumentError, "Unknown reset mode #{mode.inspect}; use #{MODES.join(' or ')}" unless MODES.include?(@mode)

    @reset_log = []
  end

  def reset_core_models
    Rails.logger.info "Starting core model reset (#{@mode} mode)..."

    validate_model_separation
    ensure_recent_backup!

    ActiveRecord::Base.transaction do
      disable_foreign_key_checks
      clear_dependent_ugc
      clear_core_models
      enable_foreign_key_checks
      
      run_seeding
    end
    
    generate_reset_report
    Rails.logger.info "Core model reset completed"
  end

  private

  def validate_model_separation
    overlap = CORE_MODELS & UGC_MODELS
    if overlap.any?
      raise "Model classification conflict: #{overlap.join(', ')} appear in both CORE_MODELS and UGC_MODELS"
    end
    
    all_models = ApplicationRecord.descendants.select { |model| model.table_exists? }.map(&:base_class).uniq
    unclassified = all_models - CORE_MODELS - UGC_MODELS
    
    if unclassified.any?
      Rails.logger.warn "Unclassified models (will be preserved): #{unclassified.map(&:name).join(', ')}"
    end
  end

  def disable_foreign_key_checks
    case ActiveRecord::Base.connection.adapter_name.downcase
    when 'postgresql'
      ActiveRecord::Base.connection.execute("SET session_replication_role = 'replica';")
    when 'mysql', 'mysql2'
      ActiveRecord::Base.connection.execute("SET FOREIGN_KEY_CHECKS = 0;")
    when 'sqlite', 'sqlite3'
      ActiveRecord::Base.connection.execute("PRAGMA foreign_keys = OFF;")
    end
  end

  def enable_foreign_key_checks
    case ActiveRecord::Base.connection.adapter_name.downcase
    when 'postgresql'
      ActiveRecord::Base.connection.execute("SET session_replication_role = 'origin';")
    when 'mysql', 'mysql2'
      ActiveRecord::Base.connection.execute("SET FOREIGN_KEY_CHECKS = 1;")
    when 'sqlite', 'sqlite3'
      ActiveRecord::Base.connection.execute("PRAGMA foreign_keys = ON;")
    end
  end

  def ensure_recent_backup!
    latest_change = DEPENDENT_UGC_MODELS.filter_map { |model| model.maximum(:updated_at) }.max
    return unless latest_change

    latest_backup = self.class.latest_backup_time
    return if latest_backup && latest_backup >= latest_change

    raise "Clear mode deletes #{DEPENDENT_UGC_MODELS.map(&:name).join(', ')} records, but the newest backup " \
          "(#{latest_backup || 'none'}) is older than the latest change to them (#{latest_change}). Run rails ugc:backup first."
  end

  def clear_dependent_ugc
    DEPENDENT_UGC_MODELS.each do |model|
      record_count = model.count
      model.delete_all
      log_model_reset(model, record_count)
      Rails.logger.info "Cleared #{record_count} records from #{model.table_name}"
    end
  end

  def clear_core_models
    CORE_MODELS.reverse.each do |model|
      begin
        record_count = model.count
        model.delete_all
        log_model_reset(model, record_count)
        Rails.logger.info "Cleared #{record_count} records from #{model.table_name}"
      rescue => e
        Rails.logger.error "Failed to clear #{model.table_name}: #{e.message}"
        raise e
      end
    end
  end

  def run_seeding
    Rails.logger.info "Running database seeding..."
    
    original_stdout = $stdout
    seed_output = StringIO.new
    $stdout = seed_output
    
    begin
      Rails.application.load_seed
      Rails.logger.info "Database seeding completed successfully"
    rescue => e
      Rails.logger.error "Database seeding failed: #{e.message}"
      raise e
    ensure
      $stdout = original_stdout
      @seed_output = seed_output.string
    end
  end

  def log_model_reset(model, record_count)
    @reset_log << {
      model_name: model.name,
      table_name: model.table_name,
      records_cleared: record_count,
      timestamp: Time.current
    }
  end

  def generate_reset_report
    report_path = Rails.root.join("tmp", "core_model_reset_#{Time.current.strftime('%Y%m%d_%H%M%S')}.yml")
    
    new_counts = CORE_MODELS.map do |model|
      { model.name => model.count }
    end.reduce(&:merge)
    
    preserved_counts = UGC_MODELS.map do |model|
      { model.name => model.count }
    end.reduce(&:merge)
    
    report = {
      reset_timestamp: Time.current,
      mode: @mode,
      core_models_reset: CORE_MODELS.map(&:name),
      ugc_models_cleared: @mode == "clear" ? DEPENDENT_UGC_MODELS.map(&:name) : [],
      ugc_models_preserved: (@mode == "clear" ? UGC_MODELS - DEPENDENT_UGC_MODELS : UGC_MODELS).map(&:name),
      reset_details: @reset_log,
      new_record_counts: new_counts,
      preserved_record_counts: preserved_counts,
      total_core_records_cleared: @reset_log.sum { |entry| entry[:records_cleared] },
      total_ugc_records_preserved: preserved_counts.values.sum,
      seed_output: @seed_output
    }
    
    File.write(report_path, report.to_yaml)
    Rails.logger.info "Reset report written to #{report_path}"
    
    Rails.logger.info "Reset Summary:"
    Rails.logger.info "  - Core models reset: #{CORE_MODELS.size}"
    Rails.logger.info "  - UGC models preserved: #{UGC_MODELS.size}"
    Rails.logger.info "  - Records cleared: #{report[:total_core_records_cleared]}"
    Rails.logger.info "  - Records preserved: #{report[:total_ugc_records_preserved]}"
    Rails.logger.info "  - New records seeded: #{new_counts.values.sum}"
  end

  def self.validate_dependencies
    puts "Analyzing UGC model dependencies..."
    puts ""
    
    polymorphic_dependencies = []
    direct_fk_dependencies = []
    
    UGC_MODELS.each do |ugc_model|
      ugc_model.reflect_on_all_associations(:belongs_to).each do |association|
        if association.polymorphic?
          target_types = get_polymorphic_target_types(ugc_model, association)
          core_target_types = target_types.select { |type| 
            begin
              klass = type.constantize
              CORE_MODELS.include?(klass)
            rescue NameError
              false
            end
          }
          
          if core_target_types.any?
            polymorphic_dependencies << {
              ugc_model: ugc_model.name,
              association: association.name,
              all_target_types: target_types,
              core_target_types: core_target_types,
              record_count: ugc_model.where.not(association.foreign_type => nil).count
            }
          end
        else
          begin
            target_class = association.klass
            if CORE_MODELS.include?(target_class)
              direct_fk_dependencies << {
                ugc_model: ugc_model.name,
                association: association.name,
                core_model: target_class.name,
                record_count: ugc_model.where.not(association.foreign_key => nil).count
              }
            end
          rescue NameError
            next
          end
        end
      end
    end
    
    if polymorphic_dependencies.any?
      puts "🔗 Polymorphic associations requiring identifier-based remapping:"
      polymorphic_dependencies.each do |dep|
        puts "  #{dep[:ugc_model]}.#{dep[:association]} (#{dep[:record_count]} records)"
        puts "    Target types: #{dep[:all_target_types].join(', ')}"
        puts "    Core models: #{dep[:core_target_types].join(', ')}"
        puts ""
      end
    else
      puts "✓ No polymorphic associations to core models found."
      puts ""
    end
    
    if direct_fk_dependencies.any?
      puts "⚠️  Direct FK dependencies to core models:"
      direct_fk_dependencies.each do |dep|
        puts "  #{dep[:ugc_model]}.#{dep[:association]} -> #{dep[:core_model]} (#{dep[:record_count]} records)"
      end
      puts "These require identifier-based remapping during restoration."
      puts ""
    else
      puts "✓ No direct FK dependencies to core models detected."
      puts ""
    end
    
    validate_identifier_coverage(polymorphic_dependencies, direct_fk_dependencies)
    
    { polymorphic: polymorphic_dependencies, direct: direct_fk_dependencies }
  end

  def self.get_polymorphic_target_types(model, association)
    type_column = "#{association.name}_type"
    model.distinct.pluck(type_column).compact.sort
  end

  def self.validate_identifier_coverage(polymorphic_deps, direct_deps)
    puts "🔍 Validating identifier remapping coverage..."
    
    all_target_types = Set.new
    
    polymorphic_deps.each do |dep|
      all_target_types.merge(dep[:core_target_types])
    end
    
    direct_deps.each do |dep|
      all_target_types.add(dep[:core_model])
    end
    
    missing_identifier_support = []
    missing_remapping_support = []
    
    all_target_types.each do |target_type|
      has_identifier_support = check_identifier_support(target_type)
      has_remapping_support = check_remapping_support(target_type)
      
      missing_identifier_support << target_type unless has_identifier_support
      missing_remapping_support << target_type unless has_remapping_support
    end
    
    if missing_identifier_support.any?
      puts "❌ Missing identifier building support for: #{missing_identifier_support.join(', ')}"
    end
    
    if missing_remapping_support.any?
      puts "❌ Missing remapping support for: #{missing_remapping_support.join(', ')}"
    end
    
    if missing_identifier_support.empty? && missing_remapping_support.empty?
      puts "✅ All target types have identifier and remapping support!"
    end
    
    puts ""
  end

  def self.check_identifier_support(target_type)
    service_file = Rails.root.join("app/services/ugc_backup_service.rb")
    return false unless File.exist?(service_file)
    
    content = File.read(service_file)
    content.include?("when #{target_type}")
  end

  def self.check_remapping_support(target_type)
    service_file = Rails.root.join("app/services/ugc_restore_service.rb")
    return false unless File.exist?(service_file)
    
    content = File.read(service_file)
    content.include?("when \"#{target_type}\"")
  end

  def self.latest_backup_time
    UgcBackupService.backup_dirs.filter_map do |dir|
      UgcBackupService.read_metadata(dir)&.dig(:backup_timestamp)
    rescue Psych::Exception
      nil
    end.max
  end

  def self.preview_reset(mode = "clear")
    puts "Core models that would be reset:"
    CORE_MODELS.each do |model|
      count = model.count rescue 0
      puts "  #{model.name}: #{count} records"
    end

    cleared = DEPENDENT_UGC_MODELS

    if cleared.any?
      puts "\nUGC models that would be cleared (ugc:restore recreates them from the latest backup):"
      cleared.each do |model|
        count = model.count rescue 0
        puts "  #{model.name}: #{count} records"
      end
    end

    puts "\nUGC models that would be preserved:"
    (UGC_MODELS - cleared).each do |model|
      count = model.count rescue 0
      puts "  #{model.name}: #{count} records"
    end
  end
end
