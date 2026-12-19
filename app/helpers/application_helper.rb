module ApplicationHelper
  


  def link_to_name(record, **options)
    link_to record.name, record, **options rescue ''
  end

  def lab_database_context
    return nil unless Rails.env.development?

    db_name = ActiveRecord::Base.connection_db_config.database.to_s
    return nil unless db_name.start_with?("athlete_ace_lab_")

    @lab_database_context ||= {}
    @lab_database_context[db_name] ||= begin
      sql = ActiveRecord::Base.sanitize_sql_array([
        "SELECT pg_catalog.shobj_description(oid, 'pg_database') FROM pg_catalog.pg_database WHERE datname = ?",
        db_name
      ])
      raw = ActiveRecord::Base.connection.select_value(sql)
      meta = raw.present? ? JSON.parse(raw) : {}
      {
        database: db_name,
        profile: meta["profile"] || db_name.delete_prefix("athlete_ace_lab_"),
        seed: meta["seed"]
      }
    rescue StandardError
      {
        database: db_name,
        profile: db_name.delete_prefix("athlete_ace_lab_"),
        seed: nil
      }
    end
  end

  
  def index_collection(collection_id, &block)
    tag.div(id: collection_id, class: "index-collection", &block)
  end
  
  def index_record(record, record_classes = nil, &block)
    attrs = {
      id: dom_id(record),
      class: [
        "index-record",
        record_classes
      ].compact.join(" ")
    }
    if TierLists.content_source_for(record.class)
      attrs[:draggable] = true
      attrs[:data] = tier_lists_draggable_data(record)
    end
    tag.div(**attrs, &block)
  end
  
  def record_info_section(&block)
    tag.div(class: "record-info", &block)
  end
  
  def record_stats_section(&block)
    tag.div(class: "record-stats", &block)
  end


  def render_collection(collection, **options)
    collection_name = collection.model_name.plural
    item_name = collection.model_name.singular
    title = options.fetch(:title, collection.model_name.human.pluralize)
    parent = options.fetch(:parent, nil)
    logo_attribute = options.fetch(:logo_attribute, :logo_url)
    count = collection.count
    items = options[:limit] ? collection.limit(options[:limit]) : collection

    tag.section class: [ "related-section", options.fetch(:css_class, collection_name) ] do
      tag.header(class: "related-header") do
        tag.div do
          tag.h2(title, class: "profile-section-title") +
            tag.p(pluralize(count, collection.model_name.human.downcase), class: "related-count")
        end +
          if options[:link_to_collection] && parent
            link_to("View all #{title.downcase}", [ parent, collection_name.to_sym ], class: "tool-button")
          end.to_s.html_safe
      end +
        if count.zero?
          tag.p("No #{title.downcase} recorded.", class: "related-empty")
        else
          tag.div(class: "related-grid") do
            safe_join(items.map do |item|
              link_to(item, id: dom_id(item), class: [ "related-record", options.fetch(:item_css_class, item_name) ]) do
                display_name_with_lazy_logo(item, logo_attribute: logo_attribute, link: false)
              end
            end)
          end
        end
    end
  end

  def external_link_to(url, **options)
    return h(url) unless url.to_s.match?(%r{\Ahttps?://}i)

    link_to url, url, **options
  end

  def person_name(record)
    record.respond_to?(:display_name) ? record.display_name : record.name
  end

  def catalog_logo_url record
    return unless record.is_a?(HasLogos)

    image = record.display_logo_image
    url_for image if image
  end

  def display_name_with_lazy_logo(record, name_attribute: :name, logo_attribute: :logo_url, name: nil, **options)
    return '' unless record

    logo_url_value = catalog_logo_url(record) if logo_attribute == :logo_url
    logo_url_value ||= record.public_send logo_attribute if record.respond_to? logo_attribute
    entity_name = if name
      name
    elsif record.respond_to?(:display_name) && %i[name full_name].include?(name_attribute)
      record.display_name
    else
      record.respond_to?(name_attribute) ? record.public_send(name_attribute) : "N/A"
    end

    default_options = {
      class: "lazy-logo-container",
      data: {
        controller: "lazy-logo",
        lazy_logo_entity_id_value: record.id,
        lazy_logo_entity_type_value: record.class.name.underscore,
        lazy_logo_url_value: logo_url_value
      }
    }
    merged_options = default_options.deep_merge(options)

    content_tag(:span, **merged_options) do
      logo_placeholder = content_tag(:span, "", class: "logo-placeholder", data: { lazy_logo_target: "image" })
      
      name_span = content_tag(:span, entity_name, data: { lazy_logo_target: "name" })
      
      unless options[:link] == false
        name_span = link_to name_span, record
      end
      
      logo_placeholder + name_span
    end
  rescue => e
    Rails.logger.error "Error in display_name_with_lazy_logo for record #{record&.id}: #{e.message}"
    entity_name || "Error"
  end
end
