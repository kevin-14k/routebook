module Routebook
  class StrongParamsExtractor
    PERMIT_PATTERN = /\.permit\(([^)]+)\)/

    def initialize(controller_class, action_name)
      @controller_class = controller_class
      @action_name = action_name
    end

    def extract
      params_method = find_params_method
      return [] unless params_method

      source = extract_source(params_method)
      return [] unless source

      parse_permitted_params(source)
    end

    private

    def find_params_method
      candidates = [
        :"#{@action_name}_params",
        :"#{@action_name.sub(/_(create|update|new)$/, '')}_params",
        :resource_params,
        :permitted_params
      ]

      candidates.find { |m| @controller_class.method_defined?(m) || @controller_class.private_method_defined?(m) }
    end

    def extract_source(method_name)
      location = @controller_class.instance_method(method_name).source_location
      return nil unless location

      file, line = location
      begin
        lines = File.readlines(file)
      rescue
        return nil
      end
      collect_method_lines(lines, line - 1)
    end

    def collect_method_lines(lines, start_idx)
      result = []
      depth = 0
      idx = start_idx

      while idx < lines.length
        line = lines[idx]
        result << line
        depth += line.scan(/\bdo\b|\bdef\b|\{/).count
        depth -= line.scan(/\bend\b|\}/).count
        break if depth <= 0 && idx > start_idx
        idx += 1
      end

      result.join
    end

    def parse_permitted_params(source)
      matches = source.scan(PERMIT_PATTERN).flatten
      return [] if matches.empty?

      matches.flat_map do |match|
        match.split(',').map do |p|
          p.strip.gsub(/[:'"]/, '').to_sym
        end.reject { |p| p.to_s.empty? }
      end.uniq
    end
  end
end
