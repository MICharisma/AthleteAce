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
        yield if block_given?
      end
    end
  end
end
