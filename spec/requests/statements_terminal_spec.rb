# frozen_string_literal: true

require "rails_helper"

RSpec.describe "AthleteAce statements terminal", type: :request do
  V2 = Terminalwire::V2
  let(:files) { {} }
  let(:config) do
    RizzSignIn::Configuration.new(env: { "RIZZ_OIDC_ISSUER" => "https://speaker.example",
      "RIZZ_OIDC_CLIENT_ID" => "athleteace:test", "RIZZ_OIDC_CLIENT_SECRET" => "test" })
  end
  let(:ace) { create(:ace) }
  let(:token) { SecureRandom.urlsafe_base64(32) }
  let(:code) { SecureRandom.urlsafe_base64(32) }
  let(:grant) do
    { "active" => true, "sub" => "linked", "aud" => AthleteAceMcp.resource, "exp" => 1.day.from_now.to_i,
      "wire_id" => "dot", "wire_label" => "Dot", "grant_id" => "terminal", "rizz_epoch" => 2,
      "scope" => AthleteAceMcp::READ }
  end

  before do
    AceRizzBinding.create!(ace: ace, rizz_sub: "linked", operation_id: SecureRandom.uuid, rizz_session_epoch: 2)
    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)
    allow(RizzSignIn).to receive(:configuration).and_return(config)
    allow(RizzWireClient).to receive(:introspect).with(token).and_return(grant)
    allow(Net::HTTP).to receive(:start).with("speaker.example", 443, hash_including(use_ssl: true)) do |&block|
      http = instance_double(Net::HTTP)
      allow(http).to receive(:request) do |request|
        fields = URI.decode_www_form(request.body).to_h
        expect(fields["client_id"]).to eq("https://athleteace.test/mcp/terminal/client.json")
        expect(request["Authorization"]).to be_nil
        case request.path
        when "/wires/oauth/token"
          expect(fields).to include("code" => code, "resource" => AthleteAceMcp.resource,
            "redirect_uri" => "https://athleteace.test/mcp/terminal/callback", "grant_type" => "authorization_code")
          expect(RizzSignIn::Client.code_challenge(fields.fetch("code_verifier"))).to eq(@login.fetch("code_challenge"))
          payload = { access_token: token, token_type: "Bearer", scope: AthleteAceMcp::READ }
        when "/wires/oauth/revoke"
          expect(fields["token"]).to eq(token)
          @revoked = true
        else
          raise "Unexpected OAuth request"
        end
        Net::HTTPOK.new("1.1", "200", "OK").tap { |reply| allow(reply).to receive(:body).and_return(payload ? payload.to_json : "") }
      end
      block.call(http)
    end
  end

  def terminal(*args, status: 0)
    output = +"".b
    transport = V2::Transport::Queue.new(sink: lambda do |bytes|
      frame = V2::Codec.decode(bytes)
      case frame["t"]
      when V2::Protocol::Type::DATA
        output << frame.fetch("bytes")
      when V2::Protocol::Type::REQUEST
        value = workstation(frame)
        transport.deliver V2::Codec.encode(V2::Frames.response_ok(sid: frame.fetch("sid"), value: value))
      end
    end)
    hello = V2::Frames.hello(protocol: 2, capabilities: V2::Protocol::CAPABILITIES,
      terminal: V2::Frames::DEFAULT_TERMINAL.merge("stdin" => { "kind" => "tty" }),
      program: { "name" => "athleteace", "args" => args }, entitlement: { "paths" => [ { "glob" => "/storage/**" } ] })
    transport.deliver V2::Codec.encode(hello)
    handler = V2::Server::Handler.new(cli_class: StatementsTerminal, verbose: true)
    expect(handler.call(transport: transport)).to eq(status), output
    output.force_encoding("UTF-8")
  end

  def workstation(frame)
    args = frame.fetch("params")
    path = args["path"]
    case frame.values_at("resource", "method")
    when %w[file exist] then files.key?(path)
    when %w[file read] then files.fetch(path)
    when %w[file write] then files[path] = args.fetch("content")
    when %w[file delete] then files.delete(path)
    when %w[directory create] then true
    when %w[browser launch]
      uri = URI(args.fetch("url"))
      expect(uri.origin + uri.path).to eq("https://speaker.example/wires/oauth/authorize")
      @login = URI.decode_www_form(uri.query).to_h
      expect(@login.fetch("state").bytesize).to be <= 256
      true
    else raise "Unexpected workstation request"
    end
  end

  def approve
    terminal "login"
    get "/mcp/terminal/callback", params: { state: @login.fetch("state"), iss: "https://speaker.example/wires", code: code }
    expect(response).to have_http_status(:ok)
  end

  it "names the launcher in help and browser instructions" do
    expect(terminal("help")).to include("athleteace-terminal catalog", "athleteace-terminal figures", "athleteace-terminal status")
    approve
    expect(response.body).to include("athleteace-terminal whoami")
  end

  it "advertises only the canonical read-only client and requires a WebSocket for commands" do
    get "/mcp/terminal/client.json"
    expect(response.parsed_body).to include("client_id" => "https://athleteace.test/mcp/terminal/client.json",
      "redirect_uris" => [ "https://athleteace.test/mcp/terminal/callback" ], "scope" => AthleteAceMcp::READ,
      "grant_types" => [ "authorization_code" ], "token_endpoint_auth_method" => "none")
    get "/mcp/terminal"
    expect(response.status).to eq(426)
  end

  it "finishes browser approval only on the initiating terminal, then revokes its grant on logout" do
    expect(terminal("catalog", status: 1)).to include("athleteace-terminal login")
    approve
    expect(@login).to include("client_id" => TerminalLogin.client_id, "scope" => AthleteAceMcp::READ,
      "resource" => AthleteAceMcp.resource, "code_challenge_method" => "S256")
    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(response.body).not_to include(code)

    initiating_session = files.dup
    files.clear
    expect(terminal("whoami", status: 1)).to include("athleteace-terminal login")
    files.replace(initiating_session)

    expect(JSON.parse(terminal("whoami"))).to include("wire" => "Dot", "scope" => AthleteAceMcp::READ)
    expect(files.keys).to eq([ "/storage/session.jwt" ])
    expect(files.values.sole).not_to include(token)
    expect(JSON.parse(terminal("catalog"))).to include("resource" => AthleteAceMcp.resource)

    terminal "logout"
    expect(@revoked).to be(true)
    expect(files).to be_empty
    expect(terminal("catalog", status: 1)).to include("athleteace-terminal login")
  end

  it "keeps the pending code if Rizz is unavailable and clears the session even if revocation fails" do
    approve
    allow(RizzSignIn::HttpClient).to receive(:request).and_raise(RizzSignIn::Unavailable)
    expect(terminal("whoami", status: 1)).to include("Rizz is unavailable")
    allow(RizzSignIn::HttpClient).to receive(:request).and_call_original
    expect(JSON.parse(terminal("whoami"))).to include("wire" => "Dot")

    allow(Net::HTTP).to receive(:start).and_raise(SocketError)
    expect(terminal("logout", status: 1)).to include("Revoke the terminal connection in Rizz")
    expect(files).to be_empty
  end

  it "rejects an untrusted issuer, invalid state, repeated callback, denied connection, and expired login" do
    terminal "login"
    params = { state: @login.fetch("state"), iss: TerminalLogin.issuer, error: "access_denied" }
    [ { iss: "https://elsewhere.example" }, { state: "other" } ].each do |change|
      get "/mcp/terminal/callback", params: params.merge(change)
      expect(response).to have_http_status(:bad_request)
    end
    get "/mcp/terminal/callback", params: params
    expect(response.body).to include("declined")
    get "/mcp/terminal/callback", params: params.except(:error).merge(code: code)
    expect(response).to have_http_status(:bad_request)
    expect(terminal("whoami", status: 1)).to include("declined")

    terminal "logout"
    terminal "login"
    travel 11.minutes
    get "/mcp/terminal/callback", params: { state: @login.fetch("state"), iss: TerminalLogin.issuer, code: code }
    expect(response).to have_http_status(:bad_request)
  end

  it "counts approved statements, searches figures, checks this Wire's statement status, and enforces read-only scope" do
    figure = create(:figure, name: "Jordan Reyes", entity_code: "FIGURE-REYES_JORDAN")
    own_statement = AttributedStatement.create!(figure: figure, entity_code: "STATEMENT-DOT_ONE",
      attribution_kind: "direct_quote", text: "Play every shift.", moderation_status: "approved",
      wire_ace: ace, wire_id: "dot", wire_grant_id: "terminal", wire_label: "Dot",
      wire_request_id: "req-1", wire_payload_digest: "digest-1")
    AttributedStatement.create!(figure: figure, entity_code: "STATEMENT-PENDING",
      attribution_kind: "direct_quote", text: "Pending quote.", moderation_status: "pending",
      wire_ace: ace, wire_id: "muse", wire_grant_id: "other", wire_label: "Muse",
      wire_request_id: "req-2", wire_payload_digest: "digest-2")

    approve
    expect(JSON.parse(terminal("catalog"))).to include("figures" => 1, "approved_statements" => 1)
    expect(JSON.parse(terminal("figures", "Reyes"))).to eq(
      "figures" => [ { "figure_code" => "FIGURE-REYES_JORDAN", "name" => "Jordan Reyes" } ]
    )
    expect(JSON.parse(terminal("status", own_statement.entity_code))).to include(
      "statement_code" => "STATEMENT-DOT_ONE", "status" => "approved"
    )
    expect(terminal("status", "STATEMENT-PENDING", status: 1)).to include("submitted by this Wire")

    grant["scope"] = "#{AthleteAceMcp::READ} #{AthleteAceMcp::WRITE}"
    expect(terminal("catalog", status: 1)).to include("Check the connection")
    grant["scope"] = AthleteAceMcp::READ
    grant["active"] = false
    expect(terminal("catalog", status: 1)).to include("Check the connection")
  end
end
