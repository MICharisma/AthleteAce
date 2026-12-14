# frozen_string_literal: true

require "json"
require "open3"
require "shellwords"
require "time"

module AthleteAce
  module Lab
    # Manages disposable local PostgreSQL template clones and Oaken scenario DBs
    # while isolating the default development DB and test DB from accidental drops.
    class Manager
      class SafetyError < StandardError; end
      class CommandError < StandardError; end

      DEFAULT_DEV_DB = "athlete_ace_development_seedtest_20261005"
      TEST_DB = "athlete_ace_test"
      TEMPLATE_DB = "athlete_ace_template_seed_base"
      LAB_DB_PREFIX = "athlete_ace_lab_"
      PROFILES = %w[happy_path adversarial layout_stress ingest_lab].freeze

      def initialize(root: Rails.root, io: $stdout)
        @root = Pathname.new(root)
        @io = io
      end

      def build_template(source_db: DEFAULT_DEV_DB, from_zero: false)
        assert_development!
        assert_safe_identifier!(source_db)
        raise SafetyError, "Refusing to snapshot test database" if source_db == TEST_DB

        drop_database_if_exists!(TEMPLATE_DB)
        if from_zero
          @io.puts "Building empty schema + catalog seed template into #{TEMPLATE_DB}..."
          exec_psql!("CREATE DATABASE #{quote_ident(TEMPLATE_DB)} ENCODING 'UTF8'")
          run_rails!(TEMPLATE_DB, "db:schema:load")
          run_rails!(TEMPLATE_DB, "db:seed", extra_env: { "SKIP_SEEDS" => "0" })
        else
          raise SafetyError, "Source database #{source_db} does not exist" unless database_exists?(source_db)

          @io.puts "Cloning #{source_db} -> #{TEMPLATE_DB}..."
          terminate_connections!(source_db)
          exec_psql!("CREATE DATABASE #{quote_ident(TEMPLATE_DB)} TEMPLATE #{quote_ident(source_db)}")
        end

        write_db_comment!(TEMPLATE_DB, {
          "role" => "template",
          "source_db" => from_zero ? "from_zero" : source_db,
          "built_at" => Time.now.utc.iso8601
        })
        @io.puts "Template ready: #{TEMPLATE_DB}"
        TEMPLATE_DB
      end

      def create(profile, seed: nil, name: nil, refresh: false)
        assert_development!
        profile = validate_profile!(profile)
        target_db = resolve_lab_db_name(name || profile)
        seed_num = Integer(seed || generate_seed)

        if database_exists?(target_db)
          raise SafetyError, "#{target_db} already exists; use `bin/lab refresh #{name || profile}`" unless refresh

          @io.puts "Refreshing existing lab DB #{target_db}..."
          drop_database_if_exists!(target_db)
        end

        build_template unless database_exists?(TEMPLATE_DB)
        terminate_connections!(TEMPLATE_DB)
        exec_psql!("CREATE DATABASE #{quote_ident(target_db)} TEMPLATE #{quote_ident(TEMPLATE_DB)}")
        # The template can predate recent migrations; migrate the clone without rewriting db/schema.rb.
        run_rails!(target_db, "runner ActiveRecord::Tasks::DatabaseTasks.migrate")

        write_db_comment!(target_db, {
          "role" => "lab",
          "profile" => profile,
          "seed" => seed_num,
          "template" => TEMPLATE_DB,
          "refreshed_at" => Time.now.utc.iso8601
        })

        if profile == "ingest_lab"
          @io.puts "Created clean ingestion sandbox #{target_db} (cloned from #{TEMPLATE_DB})."
        else
          @io.puts "Seeding Oaken scenario `cases/#{profile}` (seed=#{seed_num}) into #{target_db}..."
          run_rails!(target_db, "lab:seed[#{profile}]", extra_env: { "SCENARIO_SEED" => seed_num.to_s })
        end

        target_db
      end

      def refresh(profile, seed: nil, name: nil)
        create(profile, seed: seed, name: name, refresh: true)
      end

      def use(target)
        assert_development!
        lab_file = @root.join("tmp/lab_database")

        if target.nil? || target == "default"
          lab_file.delete if lab_file.exist?
          touch_restart!
          @io.puts "Switched puma-dev back to default dev DB (#{DEFAULT_DEV_DB})."
          return DEFAULT_DEV_DB
        end

        target_db = resolve_lab_db_name(target)
        raise SafetyError, "Lab database #{target_db} does not exist. Create it first with `bin/lab create #{target}`." unless database_exists?(target_db)

        FileUtils.mkdir_p(lab_file.dirname)
        lab_file.write("#{target_db}\n")
        touch_restart!
        @io.puts "Switched puma-dev to #{target_db} (restarted tmp/restart.txt)."
        target_db
      end

      def drop(target)
        assert_development!
        target_db = resolve_lab_db_name(target)
        drop_database_if_exists!(target_db)

        lab_file = @root.join("tmp/lab_database")
        if lab_file.exist? && lab_file.read.strip == target_db
          lab_file.delete
          touch_restart!
          @io.puts "Reset active puma-dev DB back to #{DEFAULT_DEV_DB}."
        end
        @io.puts "Dropped #{target_db}."
        target_db
      end

      def scorecard(target = nil)
        assert_development!
        target_db = target ? resolve_lab_db_name(target) : active_dev_db
        raise SafetyError, "Database #{target_db} does not exist." unless database_exists?(target_db)

        run_rails!(target_db, "lab:scorecard")
      end

      def status
        rows = query_databases
        active = active_dev_db
        @io.puts "Active dev DB (puma-dev / CLI): #{active}"
        @io.puts "Default dev DB: #{DEFAULT_DEV_DB} | Template DB: #{TEMPLATE_DB}"
        @io.puts "-" * 92
        @io.puts format("%-36s %-8s %-14s %-9s %s", "DATABASE", "SIZE", "PROFILE", "SEED", "UPDATED AT")
        @io.puts "-" * 92
        rows.each do |row|
          meta = parse_comment(row[:comment])
          marker = row[:name] == active ? "* " : "  "
          @io.puts format(
            "%-36s %-8s %-14s %-9s %s",
            "#{marker}#{row[:name]}",
            row[:size],
            meta["profile"] || meta["role"] || (row[:name] == DEFAULT_DEV_DB ? "default" : "-"),
            meta["seed"] ? meta["seed"].to_s : "-",
            meta["refreshed_at"] || meta["built_at"] || "-"
          )
        end
        rows
      end

      def validate_lab_db_name!(name)
        db = name.to_s.strip
        unless db.start_with?(LAB_DB_PREFIX) && db.length > LAB_DB_PREFIX.length && db.match?(/\Aathlete_ace_lab_[a-z0-9_]+\z/)
          raise SafetyError, "Unsafe database target #{db.inspect}; must match #{LAB_DB_PREFIX}<name> ([a-z0-9_]+)"
        end

        db
      end

      private

      def assert_development!
        env = ENV.fetch("RAILS_ENV", "development")
        raise SafetyError, "bin/lab only runs in RAILS_ENV=development (got #{env.inspect})" unless env == "development"

        db_url = ENV["DATABASE_URL"].to_s
        if !db_url.empty? && !db_url.match?(%r{\Apostgres(?:ql)?://(?:[^@/]+@)?(?:localhost|127\.0\.0\.1|::1)(?::\d+)?/}i)
          raise SafetyError, "Refusing to operate against non-localhost DATABASE_URL"
        end
      end

      def assert_safe_identifier!(name)
        raise SafetyError, "Invalid PostgreSQL identifier: #{name.inspect}" unless name.to_s.match?(/\A[a-zA-Z_][a-zA-Z0-9_]*\z/)
      end

      def validate_profile!(profile)
        p = profile.to_s.strip
        raise SafetyError, "Unknown lab profile #{p.inspect}. Choose one of: #{PROFILES.join(', ')}" unless PROFILES.include?(p)

        p
      end

      def resolve_lab_db_name(name)
        raw = name.to_s.strip
        candidate = raw.start_with?(LAB_DB_PREFIX) ? raw : "#{LAB_DB_PREFIX}#{raw}"
        validate_lab_db_name!(candidate)
      end

      def active_dev_db
        env_db = ENV["ATHLETE_ACE_DEV_DATABASE"].to_s.strip
        return env_db unless env_db.empty?

        lab_file = @root.join("tmp/lab_database")
        if lab_file.exist?
          content = lab_file.read.strip
          return content unless content.empty?
        end

        DEFAULT_DEV_DB
      end

      def generate_seed
        (Time.now.to_i % 900_000) + 100_000
      end

      def database_exists?(db_name)
        assert_safe_identifier!(db_name)
        out = exec_psql!("SELECT 1 FROM pg_database WHERE datname = #{quote_literal(db_name)}")
        out.strip == "1"
      end

      def drop_database_if_exists!(db_name)
        assert_safe_identifier!(db_name)
        raise SafetyError, "Refusing to drop protected DB #{db_name}" unless db_name == TEMPLATE_DB || db_name.start_with?(LAB_DB_PREFIX)
        return unless database_exists?(db_name)

        terminate_connections!(db_name)
        exec_psql!("DROP DATABASE #{quote_ident(db_name)}")
      end

      def terminate_connections!(db_name)
        assert_safe_identifier!(db_name)
        exec_psql!(<<~SQL)
          SELECT pg_terminate_backend(pid)
          FROM pg_stat_activity
          WHERE datname = #{quote_literal(db_name)}
            AND pid <> pg_backend_pid();
        SQL
      end

      def write_db_comment!(db_name, metadata)
        assert_safe_identifier!(db_name)
        exec_psql!("COMMENT ON DATABASE #{quote_ident(db_name)} IS #{quote_literal(JSON.generate(metadata))}")
      end

      def query_databases
        sql = <<~SQL
          SELECT d.datname,
                 pg_size_pretty(pg_database_size(d.datname)),
                 COALESCE(pg_catalog.shobj_description(d.oid, 'pg_database'), '')
          FROM pg_catalog.pg_database d
          WHERE d.datname = #{quote_literal(DEFAULT_DEV_DB)}
             OR d.datname = #{quote_literal(TEMPLATE_DB)}
             OR d.datname LIKE 'athlete_ace_lab_%'
          ORDER BY
            CASE
              WHEN d.datname = #{quote_literal(DEFAULT_DEV_DB)} THEN 0
              WHEN d.datname = #{quote_literal(TEMPLATE_DB)} THEN 1
              ELSE 2
            END,
            d.datname;
        SQL
        out = exec_psql!(sql, field_separator: "\t")
        out.lines.filter_map do |line|
          parts = line.chomp.split("\t", 3)
          next if parts[0].to_s.empty?

          { name: parts[0], size: parts[1].to_s, comment: parts[2].to_s }
        end
      end

      def parse_comment(raw)
        return {} if raw.nil? || raw.strip.empty?

        JSON.parse(raw)
      rescue JSON::ParserError
        {}
      end

      def exec_psql!(sql, field_separator: nil)
        cmd = [ "psql", "-d", "postgres", "-X", "-t", "-A", "-v", "ON_ERROR_STOP=1" ]
        cmd.push("-F", field_separator) if field_separator
        cmd.push("-c", sql)
        stdout, stderr, status = Open3.capture3(*cmd)
        raise CommandError, "psql failed (#{status.exitstatus}): #{stderr.strip}" unless status.success?

        stdout
      end

      def run_rails!(db_name, task_cmd, extra_env: {})
        env = { "RAILS_ENV" => "development", "ATHLETE_ACE_DEV_DATABASE" => db_name }.merge(extra_env)
        system(env, @root.join("bin/rails").to_s, *Shellwords.split(task_cmd), chdir: @root.to_s) ||
          raise(CommandError, "bin/rails #{task_cmd} failed against #{db_name}")
      end

      def touch_restart!
        FileUtils.mkdir_p(@root.join("tmp"))
        FileUtils.touch(@root.join("tmp/restart.txt"))
      end

      def quote_ident(name)
        assert_safe_identifier!(name)
        %("#{name}")
      end

      def quote_literal(str)
        "'#{str.to_s.gsub("'", "''")}'"
      end
    end
  end
end
