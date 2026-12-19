class Admin::DirectoryPage < Admin::Page
  def initialize(directory)
    @directory = directory
  end

  def filters(url, submit:, clear: url, &)
    render Admin::DirectoryFilters.new(@directory, url, submit: submit, clear: clear), &
  end

  def results(records, pagy, noun, note)
    p(class: "round-caption") { "#{pluralize(pagy.count, "matching #{noun}")} · #{note}" }
    yield
    if records.empty?
      section(class: "round-panel") do
        h2 { "No matching #{noun.pluralize}." }
        p { "Try another name or change the filters." }
      end
    end
    pagination pagy
  end
end
