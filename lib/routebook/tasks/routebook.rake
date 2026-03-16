namespace :routebook do
  desc 'Generate .http files from Rails routes and controller annotations'
  task collect: :environment do
    controller_filter = ENV['CONTROLLER']
    output_override   = ENV['OUTPUT']

    Routebook.config.output_dir = output_override if output_override

    endpoints = Routebook::Extractor.new.extract

    if controller_filter
      endpoints.select! { |e| e[:controller].include?(controller_filter) }
    end

    if endpoints.empty?
      puts 'No endpoints found.'
      next
    end

    written = Routebook::HttpFileWriter.new(endpoints).write

    puts "\nRoutebook — generated #{written.length} file(s):"
    written.each { |f| puts "  #{f}" }
    puts "\nEnvironments: #{Routebook.config.output_dir}/environments/"
  end

  desc 'Start the Routebook UI server'
  task serve: :environment do
    require 'rack'

    port = ENV.fetch('PORT', 7777).to_i

    puts "Routebook UI → http://localhost:#{port}"
    puts "Collections from: #{Routebook.config.output_dir}/"
    puts "Press Ctrl+C to stop\n\n"

    system("open http://localhost:#{port}") if RUBY_PLATFORM.include?('darwin')

    Rack::Server.start(
      app: Routebook::Server.new,
      Port: port,
      server: 'webrick',
      AccessLog: []
    )
  end

  desc 'Remove all generated .http files'
  task clean: :environment do
    dir = Routebook.config.output_dir
    if Dir.exist?(dir)
      FileUtils.rm_rf(dir)
      puts "Removed #{dir}/"
    else
      puts 'Nothing to clean.'
    end
  end
end
