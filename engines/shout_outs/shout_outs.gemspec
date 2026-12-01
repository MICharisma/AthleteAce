Gem::Specification.new do |spec|
  spec.name = "shout_outs"
  spec.version = "0.1.0"
  spec.summary = "Shared Rails components for MICharisma shout-outs"
  spec.authors = [ "MICharisma" ]
  spec.required_ruby_version = ">= 3.2"
  spec.files = Dir.chdir(__dir__) { Dir["{app,config,db,lib}/**/*", "README.md"].select { |path| File.file?(path) } }
  spec.add_dependency "pagy", ">= 43", "< 44"
  spec.add_dependency "turbo-rails"
  spec.add_dependency "rails", ">= 8.1", "< 9"
end
