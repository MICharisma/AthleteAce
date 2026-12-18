require "rails_helper"

RSpec.describe "AthleteAce statement MCP", type: :request do
  let(:ace) { create(:ace, :admin) }
  let(:binding) { AceRizzBinding.create!(ace: ace, rizz_sub: "athleteace-subject", operation_id: SecureRandom.uuid, rizz_session_epoch: 3) }
  let(:config) do
    RizzSignIn::Configuration.new(env: { "RIZZ_OIDC_ISSUER" => "https://speaker.example",
      "RIZZ_OIDC_CLIENT_ID" => "athleteace:pilot", "RIZZ_OIDC_CLIENT_SECRET" => "test +&" })
  end
  let(:grant) do
    { "active" => true, "sub" => binding.rizz_sub, "aud" => AthleteAceMcp.resource, "exp" => 1.hour.from_now.to_i,
      "rizz_epoch" => 3, "wire_id" => "dot", "grant_id" => "grant/dot", "wire_label" => "Dot",
      "scope" => "athleteace:statements:write athleteace:statements:read" }
  end
  let!(:figure) { create(:figure, name: "Jordan Reyes", entity_code: "FIGURE-REYES_JORDAN") }
  let(:skill) { Rails.root.join("mcp/skills/athlete-statements/SKILL.md").read }
  let(:statement) { JSON.parse(skill[/^```json\n(.*?)\n```/m, 1]) }

  before do
    allow(RizzSignIn).to receive(:configuration).and_return(config)
    allow(RizzSignIn::HttpClient).to receive(:request) do |request, uri, reject_client_error:|
      expect(uri.to_s).to eq("https://speaker.example/wires/introspect")
      expect(request["Authorization"]).to eq("Basic #{Base64.strict_encode64('athleteace%3Apilot:test+%2B%26')}")
      case URI.decode_www_form(request.body)
      when [ [ "token", "dot+token" ] ] then grant
      when [ [ "token", "muse-token" ] ] then grant.merge("wire_id" => "muse", "grant_id" => "grant-muse")
      else { "active" => false }
      end
    end
  end

  def rpc(method, params = {}, token: "dot+token", modern: false)
    headers = { "Accept" => "application/json, text/event-stream", "Content-Type" => "application/json" }
    if modern
      headers["Mcp-Method"] = method
      headers["Mcp-Name"] = params[:name] if params[:name]
      headers["Mcp-Protocol-Version"] = "2026-07-28"
      params = params.merge(_meta: { "io.modelcontextprotocol/protocolVersion" => "2026-07-28",
        "io.modelcontextprotocol/clientCapabilities" => { elicitation: { form: {} } } })
    end
    headers["Authorization"] = "Bearer #{token}" if token
    post "/mcp", headers: headers, params: { jsonrpc: "2.0", id: 1, method: method, params: params }.to_json
    response.parsed_body
  end

  def call_tool(name, arguments, **options)
    rpc("tools/call", { name: name, arguments: arguments }, **options).fetch("result")
  end

  def result_of(name, arguments, **options)
    result = call_tool(name, arguments, **options)
    expect(result["isError"]).to be_falsey, result.inspect
    expect(JSON.parse(result.fetch("content").sole.fetch("text"))).to eq(result.fetch("structuredContent"))
    result.fetch("structuredContent")
  end

  it "advertises only AthleteAce permissions, the three typed tools and the working skill" do
    get "/.well-known/oauth-protected-resource/mcp"
    expect(response.parsed_body).to include("resource" => AthleteAceMcp.resource,
      "authorization_servers" => [ "https://speaker.example/wires" ], "scopes_supported" => grant["scope"].split)
    expect(rpc("tools/list").dig("result", "tools").pluck("name")).to match_array(%w[find_figures submit_statement get_statement_status list_skills get_skill])
    uri = rpc("skills/list").dig("result", "skills").sole.fetch("uri")
    expect(rpc("resources/read", { uri: uri }).dig("result", "contents").sole.fetch("text")).to eq(skill)
    expect(result_of("list_skills", {}).fetch("skills").sole).to include("name" => "athlete-statements", "uri" => uri)
    expect(result_of("get_skill", { name: "athlete-statements" })).to include("name" => "athlete-statements", "uri" => uri, "content" => skill)
    grant["scope"] = AthleteAceMcp::WRITE
    expect(result_of("get_skill", { name: "athlete-statements" }).fetch("content")).to eq(skill)
    expect(call_tool("get_skill", { name: "nonexistent" })["isError"]).to be(true)
  end

  it "rejects missing, revoked, Spindrift and stale access even for a signed-in admin" do
    sign_in ace
    [ nil, "revoked" ].each do |token|
      rpc("tools/list", token: token)
      expect(response).to have_http_status(:unauthorized)
    end
    grant["aud"] = "https://spindrift.test/mcp"
    rpc("tools/list")
    expect(response).to have_http_status(:unauthorized)
    grant["aud"] = AthleteAceMcp.resource
    binding.update!(rizz_session_epoch: 4)
    rpc("tools/list")
    expect(response).to have_http_status(:unauthorized)
  end

  it "requires the correct scope on every call" do
    grant["scope"] = AthleteAceMcp::READ
    rpc("tools/call", { name: "submit_statement", arguments: statement })
    expect(response).to have_http_status(:forbidden)
    expect(response.headers["WWW-Authenticate"]).to include(AthleteAceMcp::WRITE)
    expect(AttributedStatement.count).to eq(0)
    grant["scope"] = AthleteAceMcp::WRITE
    rpc("tools/call", { name: "find_figures", arguments: { query: "Jordan" } })
    expect(response).to have_http_status(:forbidden)
  end

  it "takes the skill example through independent revision review and reports only to this Wire" do
    expect(result_of("find_figures", { query: "Reyes" })["figures"].sole["figure_code"]).to eq(figure.entity_code)
    receipt = result_of("submit_statement", statement)
    expect(result_of("submit_statement", statement.reverse_each.to_h)).to eq(receipt)
    expect(call_tool("submit_statement", statement.merge("context" => "Changed"))["isError"]).to be(true)
    claim = AttributedStatement.sole
    expect(claim).to have_attributes(wire_label: "Dot", wire_id: "dot", wire_grant_id: "grant/dot", wire_ace: ace)
    expect(claim.attestations.sole).to have_attributes(body: statement["excerpt"], entered_by: ace, captured_at: be_present)
    expect(AttributedStatement.published).to be_empty
    expect(result_of("get_statement_status", receipt)["status"]).to eq("pending")
    expect(call_tool("get_statement_status", receipt, token: "muse-token")["isError"]).to be(true)
    fields = { review_action: "publish", revision: claim.moderation_revision, status: "pending", digest: claim.review_digest }
    sign_in ace
    get admin_figure_claim_path("statement", claim)
    expect(response.body).to include("Another admin must review", "Wire Dot")
    expect(response.body).not_to include("Publish revision")
    post admin_review_figure_claim_path("statement", claim), params: fields
    expect(response).to have_http_status(:forbidden)
    sign_out ace
    reviewer = create(:ace, :admin)
    sign_in reviewer
    post admin_review_figure_claim_path("statement", claim), params: fields
    expect(response).to have_http_status(:see_other)
    expect(AttributedStatement.published.sole).to eq(claim)
    expect(claim.moderation_decisions.sole.actor).to eq(reviewer)
    expect(result_of("get_statement_status", receipt)["status"]).to eq("approved")
    expect(InEarMonitor::Outbox.where(sub: binding.rizz_sub).pluck(:event)).to include("wire_proposal_submitted", "catalog_submission_reviewed")
    claim.attestations.sole.update!(context: "Updated attribution")
    expect(result_of("get_statement_status", receipt)["status"]).to eq("pending")
    expect(AttributedStatement.published).to be_empty
  end

  it "accepts a sourced paraphrase from an ordinary Ace and keeps rejection reasons private" do
    ace.update!(role: "fan")
    receipt = result_of("submit_statement", statement.merge("attribution_kind" => "attributed_paraphrase",
      "text" => "Reyes practices footwork to salsa."))
    claim = AttributedStatement.sole
    FigureClaims::Review.call(claim: claim, actor: create(:ace, :admin), action: "reject",
      status: "pending", revision: claim.moderation_revision, reason: "Check original interview")
    status = result_of("get_statement_status", receipt)
    expect(status).to eq(receipt.merge("status" => "rejected", "revision" => claim.moderation_revision))
    expect(InEarMonitor::Outbox.find_by!(event: "catalog_submission_reviewed").details).to include("status" => "rejected", "wire_id" => "dot")
  end

  it "never records missing support, unsafe URLs or quotes absent from the passage" do
    { "text" => "They never said this.", "source_url" => "javascript:hello", "context" => " " }.each do |field, value|
      expect(call_tool("submit_statement", statement.merge(field => value))["isError"]).to be(true)
    end
    expect(AttributedStatement.count).to eq(0)
    expect(Attestation.count).to eq(0)
  end

  it "supports explicit titles and optional form elicitation without creating abandoned submissions" do
    params = { name: "submit_statement", arguments: statement.except("source_title") }
    expect(rpc("tools/call", params).dig("result", "isError")).to be(true)
    reply = rpc("tools/call", params, modern: true).fetch("result")
    expect(reply.dig("inputRequests", "source_title", "method")).to eq("elicitation/create")
    params[:inputResponses] = { source_title: { action: "decline" } }
    expect(rpc("tools/call", params, modern: true).dig("result", "isError")).to be(true)
    expect(AttributedStatement.count).to eq(0)
    params[:inputResponses] = { source_title: { action: "accept", content: { title: "Preseason" } } }
    rpc("tools/call", params, modern: true)
    expect(Attestation.sole.source_title).to eq("Preseason")
  end
end
