require 'rails/generators'

module Routebook
  module Generators
    class CollectGenerator < Rails::Generators::Base
      desc 'Generate .http request files from Rails routes and controller annotations'

      class_option :controller, type: :string, default: nil,
        desc: 'Only generate for a specific controller (e.g. api/v1/campaigns)'

      class_option :output, type: :string, default: nil,
        desc: 'Override output directory'

      def generate
        Routebook.config.output_dir = options[:output] if options[:output]

        say "Routebook — collecting endpoints...", :cyan

        endpoints = Routebook::Extractor.new.extract

        if options[:controller]
          endpoints.select! { |e| e[:controller].include?(options[:controller]) }
        end

        if endpoints.empty?
          say "No endpoints found.", :yellow
          return
        end

        written = Routebook::HttpFileWriter.new(endpoints).write

        say "\nGenerated #{written.length} file(s):", :green
        written.each { |f| say "  #{f}", :white }
        say "\nEnvironment files written to #{Routebook.config.output_dir}/environments/", :cyan
      end
    end
  end
end
