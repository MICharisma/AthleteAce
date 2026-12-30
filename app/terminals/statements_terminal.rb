# frozen_string_literal: true

class StatementsTerminal < Thor
  include Terminalwire::V2::Server::Thor

  def self.basename = "athleteace-terminal"

  # Terminalwire dispatches outside the request thread. Give each command its
  # own Rails execution context, including connection and Current cleanup.
  def self.terminalwire(...)
    Rails.application.executor.wrap { super }
  rescue TerminalLogin::Error => error
    raise Thor::Error, error.message
  rescue RizzSignIn::Unavailable, RizzWireClient::ServiceUnavailable
    raise Thor::Error, "Rizz is unavailable. Try again later."
  end

  desc "login", "Open Rizz to approve a read-only AthleteAce Wire"
  def login
    browser.launch connection.start
    puts "Choose a Wire in Rizz, approve read-only statement access, then run athleteace-terminal whoami."
  end

  desc "whoami", "Check the Wire and the AthleteAce server"
  def whoami
    actor = connection.identity
    puts JSON.generate(resource: AthleteAceMcp.resource, wire: actor.wire_label, scope: AthleteAceMcp::READ)
  end

  desc "logout", "Revoke this terminal connection and remove its session"
  def logout
    connection.logout
    puts "Signed out of this terminal."
  end

  desc "catalog", "Count public AthleteAce catalog records"
  def catalog
    connection.identity
    puts JSON.generate(
      resource: AthleteAceMcp.resource,
      figures: Figure.count,
      teams: Team.count,
      sports: Sport.count,
      approved_statements: AttributedStatement.published.count
    )
  end

  desc "figures QUERY", "Search figures by name"
  option :limit, type: :numeric, default: 25, desc: "Maximum matches to return (1 to 100)"
  def figures(query)
    connection.identity
    term = query.to_s.strip
    raise Thor::Error, "Supply a name." if term.empty?

    limit = options[:limit].to_i.clamp(1, 100)
    matches = Figure.matching_name(term).order(:entity_code).limit(limit)
    puts JSON.generate(figures: matches.map { |figure| { figure_code: figure.entity_code, name: figure.display_name } })
  end

  desc "status STATEMENT_CODE", "Check the review outcome for a statement from this Wire"
  def status(statement_code)
    actor = connection.identity
    code = statement_code.to_s.strip
    raise Thor::Error, "Supply a statement code." if code.empty?

    puts JSON.generate(AthleteAceMcp::Statements.status(actor, statement_code: code))
  rescue ActiveRecord::RecordNotFound
    raise Thor::Error, "Use a statement code submitted by this Wire."
  end

  private

  def connection
    raise Thor::Error, "Allow Terminalwire session storage for this server." unless context.storage_path
    TerminalLogin.new(session)
  end
end
