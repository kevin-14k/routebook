require 'rails/railtie'

module Routebook
  class Railtie < Rails::Railtie
    railtie_name :routebook

    rake_tasks do
      load File.join(__dir__, 'tasks/routebook.rake')
    end

    generators do
      require 'routebook/generators/collect_generator'
    end
  end
end
