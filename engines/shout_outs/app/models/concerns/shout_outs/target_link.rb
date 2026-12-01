# Included by the host's target link model, which stores target_type and
# target_id. Both scopes compose each registered handler's contexts into SQL.
module ShoutOuts::TargetLink
  extend ActiveSupport::Concern

  class_methods do
    # Links whose target belongs to any of the context ids. ids may be a value,
    # an array, or a relation that selects one column.
    def in_context(kind, ids, types: nil)
      conditions = context_sources(kind, types).map do |type, contexts|
        matching = unscoped.from(contexts, :contexts).where(contexts: { context_id: ids }).select("contexts.target_id")
        unscoped.where(target_type: type, target_id: matching)
      end
      return none if conditions.empty?

      where(conditions.reduce(:or).where_clause.ast)
    end

    # Joins each link to its target's contexts of the given kind, exposing
    # contexts.context_id for grouping. A target in no such context drops out.
    def with_context(kind, types: nil)
      sources = context_sources(kind, types).map do |type, contexts|
        "SELECT #{connection.quote(type)}::text AS target_type, source.target_id, source.context_id FROM (#{contexts.to_sql}) AS source"
      end
      return none if sources.empty?

      joins(<<~SQL.squish)
        INNER JOIN (#{sources.join(" UNION ALL ")}) AS contexts
          ON contexts.target_type = #{quoted_table_name}.target_type AND contexts.target_id = #{quoted_table_name}.target_id
      SQL
    end

    private

    def context_sources(kind, types)
      handlers = ShoutOuts::TargetHandler.registry
      handlers = handlers.slice(*Array(types)) if types
      handlers.filter_map { |type, handler| (contexts = handler.contexts(kind)) && [ type, contexts ] }
    end
  end
end
