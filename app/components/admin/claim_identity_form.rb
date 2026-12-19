# frozen_string_literal: true

class Admin::ClaimIdentityForm < Admin::ClaimForm
  def initialize(kind:, record:, error:)
    @kind = kind
    @record = record
    @error = error
  end

  def view_template
    editor :record, admin_create_claim_identity_path(@kind) do
      field :name, @record.name, required: true
      field :entity_code, nil, label: "Entity code", hint: "Leave blank to build one from the name."
      Admin::ClaimIdentitiesController::FIELDS.fetch(@kind).without("name").each do |key|
        if %w[description routine].include?(key)
          paragraph key, @record.public_send(key), hint: ("The concrete method the source describes, without assigning it a purpose." if key == "routine")
        else
          field key, @record.public_send(key)
        end
      end
      actions "Add #{@kind}"
    end
  end
end
