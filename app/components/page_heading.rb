class PageHeading < ApplicationComponent
  def initialize(title, eyebrow:)
    @title = title
    @eyebrow = eyebrow
  end

  def view_template
    header(class: "browse-header") do
      div do
        p(class: "eyebrow") { @eyebrow }
        h1(class: "page-title") { @title }
        yield self if block_given?
      end
      @actions&.call
    end
  end

  def intro(text)
    p(class: "round-intro") { text }
  end

  # Links and tools sit beside the title and description, outside their text column.
  def actions(css_class = nil, &block)
    @actions = css_class ? -> { div(class: css_class, &block) } : block
    nil
  end
end
