require 'json'

module Routebook
  class HttpParser
    VERB_PATTERN = /^(GET|POST|PUT|PATCH|DELETE|HEAD|OPTIONS)\s+(.+)$/
    HEADER_PATTERN = /^([A-Za-z][\w-]+):\s*(.+)$/
    ENDPOINT_SEPARATOR = /^###\s+(.+)$/

    def initialize(config = Routebook.config)
      @config = config
    end

    def parse_all
      dir = @config.output_dir
      return [] unless Dir.exist?(dir)

      http_files = Dir.glob(File.join(dir, '**', '*.http')).sort
      http_files.map { |file| parse_file(file) }.compact
    end

    def parse_file(file_path)
      content = File.read(file_path)
      relative = file_path.sub(/^#{Regexp.escape(@config.output_dir)}\/?/, '')
      controller = relative.sub(/\.http$/, '')

      endpoints = parse_endpoints(content)
      return nil if endpoints.empty?

      {
        controller: controller,
        file: file_path,
        endpoints: endpoints
      }
    end

    def parse_environments
      env_dir = File.join(@config.output_dir, 'environments')
      return {} unless Dir.exist?(env_dir)

      envs = {}
      Dir.glob(File.join(env_dir, '*.json')).each do |file|
        name = File.basename(file, '.json')
        envs[name] = JSON.parse(File.read(file))
      rescue JSON::ParserError
        next
      end
      envs
    end

    private

    def parse_endpoints(content)
      blocks = content.split(/(?=^###\s)/m).reject { |b| b.strip.empty? }
      blocks.filter_map { |block| parse_block(block) }
    end

    def parse_block(block)
      lines = block.lines.map(&:rstrip)
      return nil unless lines.first&.match?(ENDPOINT_SEPARATOR)

      name = lines.first.match(ENDPOINT_SEPARATOR)[1]
      method = nil
      url = nil
      headers = {}
      body = nil
      in_body = false
      body_lines = []

      lines[1..].each do |line|
        if in_body
          body_lines << line
        elsif method.nil? && (m = line.match(VERB_PATTERN))
          method = m[1]
          url = m[2]
        elsif !method.nil? && (m = line.match(HEADER_PATTERN))
          headers[m[1]] = m[2]
        elsif !method.nil? && line.strip.empty?
          in_body = true
        end
      end

      return nil unless method && url

      body = body_lines.join("\n").strip if body_lines.any?
      body = nil if body&.empty?

      {
        name: name,
        method: method,
        url: url,
        path: url.sub(/\{\{base_url\}\}/, '').split('?').first,
        headers: headers,
        body: body
      }
    end

  end
end
