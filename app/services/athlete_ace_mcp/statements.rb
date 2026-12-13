module AthleteAceMcp
  module Statements
    def self.submit(actor, figure_code:, attribution_kind:, text:, source_url:, source_title:, excerpt:, context:, request_id:)
      fields = [ figure_code, attribution_kind, text, source_url, source_title, excerpt, context, request_id ]
      raise ArgumentError, "Complete all statement and source fields." if fields.any?(&:blank?)
      raise ArgumentError, "Source title is too long." if source_title.length > 500
      uri = URI.parse(source_url)
      raise ArgumentError, "Supply a public HTTPS source URL." unless uri.is_a?(URI::HTTPS) && uri.host.present? && !uri.userinfo
      if attribution_kind == "direct_quote" && !excerpt.include?(text)
        raise ArgumentError, "A direct quote must appear verbatim in the excerpt. Use attributed_paraphrase for a summary."
      end

      digest = Digest::SHA256.hexdigest(JSON.generate(fields))
      actor.account.with_lock do
        previous = owned_by(actor).find_by(wire_request_id: request_id)
        if previous
          raise ArgumentError, "Use a new request ID for a changed statement." unless previous.wire_payload_digest == digest
          next { statement_code: previous.entity_code }
        end

        statement = owned_by(actor).create!(figure: Figure.find_by!(entity_code: figure_code),
          entity_code: FigureClaims::Codes.generate("STATEMENT"), attribution_kind: attribution_kind, text: text,
          wire_grant_id: actor.grant_id, wire_label: actor.wire_label, wire_request_id: request_id, wire_payload_digest: digest)
        statement.attestations.create!(entity_code: FigureClaims::Codes.generate("ATTESTATION"), content_form: "text",
          url: source_url, source_title: source_title, body: excerpt, context: context, entered_by: actor.account, captured_at: Time.current)
        InEarMonitor::Outbox.record(actor.account, "wire_proposal_submitted",
          { wire_id: actor.wire_id, statement_code: statement.entity_code })
        { statement_code: statement.entity_code }
      end
    rescue URI::InvalidURIError
      raise ArgumentError, "Supply a public HTTPS source URL."
    end

    def self.status(actor, statement_code:)
      statement = owned_by(actor).find_by!(entity_code: statement_code)
      { statement_code: statement.entity_code, status: statement.moderation_status, revision: statement.moderation_revision }
    end

    def self.owned_by(actor)
      AttributedStatement.where(wire_ace: actor.account, wire_id: actor.wire_id)
    end
    private_class_method :owned_by
  end
end
