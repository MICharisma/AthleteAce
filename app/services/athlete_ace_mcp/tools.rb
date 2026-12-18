require "mixing_board/wire_tools"

module AthleteAceMcp
  module Tools
    SCOPES = MixingBoard::Privileges::STATEMENT_WIRE_SCOPES
    SKILLS = MCP::Skill.from_directory(Rails.root.join("mcp/skills")).freeze
    TEXT = { type: "string", minLength: 1 }.freeze
    CODE = TEXT.merge(maxLength: 160).freeze

    def self.build(identity, &insufficient_scope)
      tools = definitions
      server = MCP::Server.new(name: "athlete-statements", version: "1.0.0", tools: tools, skills: SKILLS,
        instructions: MixingBoard::WireTools::SKILL_INSTRUCTIONS,
        server_context: identity, capabilities: { tools: {}, resources: {} })
      MixingBoard::WireTools.authorize(server, tools, SCOPES, identity, &insufficient_scope)
    end

    def self.object(properties, required = properties.keys)
      { type: "object", properties: properties, required: required, additionalProperties: false }
    end

    def self.definitions
      @definitions ||= begin
        fields = { figure_code: CODE, attribution_kind: { type: "string", enum: %w[direct_quote attributed_paraphrase] },
          text: TEXT.merge(maxLength: 2000), source_url: TEXT.merge(maxLength: 2048), source_title: TEXT.merge(maxLength: 500),
          excerpt: TEXT.merge(maxLength: 5000), context: TEXT.merge(maxLength: 2000), request_id: TEXT.merge(maxLength: 128) }
        figures = object(figures: { type: "array", items: object(figure_code: TEXT, name: TEXT) })
        status = object(statement_code: TEXT, status: TEXT, revision: { type: "integer" })
        [
          tool("find_figures", "Search AthleteAce by name. Confirm the right person before submitting.",
            object(query: TEXT.merge(maxLength: 120)), figures) do |_actor, args|
            query = args.fetch(:query).strip
            raise ArgumentError, "Supply a name." if query.empty?
            matches = Figure.matching_name(query).order(:entity_code).limit(10)
            { figures: matches.map { |figure| { figure_code: figure.entity_code, name: figure.display_name } } }
          end,
          tool("submit_statement", "Propose a quote or paraphrase for independent review. Include the HTTPS source, excerpt and context. Reuse request_id only for identical retries.",
            object(fields, fields.keys.excluding(:source_title)), object(statement_code: TEXT)) do |actor, args|
            unless args.key?(:source_title)
              answer = actor.input_response("source_title")
              next MixingBoard::WireTools.request_title(actor, site: "AthleteAce", field: "source_title") unless answer
              unless answer.is_a?(Hash) && answer[:action] == "accept" && answer[:content].is_a?(Hash) && answer[:content][:title].is_a?(String)
                raise ArgumentError, "Source title declined or missing. Nothing was submitted."
              end
              args[:source_title] = answer[:content][:title]
            end
            Statements.submit(actor, **args)
          end,
          tool("get_statement_status", "Check the current revision and review outcome for this Wire’s statement.",
            object(statement_code: CODE), status) do |actor, args|
            Statements.status(actor, **args)
          end
        ] + MixingBoard::WireTools.skill_tools(SKILLS)
      end
    end

    def self.tool(name, description, input, output, &operation)
      MCP::Tool.define(name: name, description: description, input_schema: input, output_schema: output,
        annotations: { read_only_hint: SCOPES.fetch(name) == READ, destructive_hint: false, open_world_hint: false }) do |server_context:, **args|
        result = operation.call(server_context, args)
        next result if result.is_a?(MCP::Server::InputRequiredResult)
        MCP::Tool::Response.new([ { type: "text", text: result.to_json } ], structured_content: result)
      rescue ActiveRecord::RecordNotFound
        AthleteAceMcp::Tools.error("Check the figure code or use a statement code from this Wire.")
      rescue ActiveRecord::RecordInvalid, ArgumentError => error
        AthleteAceMcp::Tools.error(error.message)
      end
    end

    def self.error(message)
      result = { error: message }
      MCP::Tool::Response.new([ { type: "text", text: result.to_json } ], structured_content: result, error: true)
    end
  end
end
