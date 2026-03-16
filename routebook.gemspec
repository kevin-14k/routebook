require_relative 'lib/routebook/version'

Gem::Specification.new do |spec|
  spec.name        = 'routebook'
  spec.version     = Routebook::VERSION
  spec.authors     = ['Kevin']
  spec.summary     = 'Generate .http request files from Rails routes and controller annotations'
  spec.description = 'Routebook introspects your Rails routes, controller annotations, and strong params to generate git-friendly .http request files — a living API collection that lives in your repo.'
  spec.license     = 'MIT'

  spec.required_ruby_version = '>= 3.0'

  spec.files = Dir['lib/**/*', 'README.md', 'LICENSE']
  spec.require_paths = ['lib']

  spec.add_dependency 'railties', '>= 6.0'
  spec.add_dependency 'webrick', '>= 1.7'
  spec.add_dependency 'rack', '>= 2.0'

  spec.add_development_dependency 'rspec', '~> 3.0'
  spec.add_development_dependency 'rspec-rails'
end
