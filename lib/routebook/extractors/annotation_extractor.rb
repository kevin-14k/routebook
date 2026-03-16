module Routebook
  class AnnotationExtractor
    PARAM_PATTERN = /^#\s*@params?\s+(.+)$/
    DESC_PATTERN  = /^#\s*@desc\s+(.+)$/
    AUTH_PATTERN  = /^#\s*@auth\s+(true|false)$/
    BODY_PATTERN  = /^#\s*@body\s+(.+)$/

    def initialize(controller_class, action_name)
      @controller_class = controller_class
      @action_name = action_name
    end

    def extract
      return {} unless source_location

      begin
        lines = File.readlines(source_location[0])
      rescue
        return {}
      end
      action_line = source_location[1]

      annotation_lines = collect_annotation_lines(lines, action_line)
      parse_annotations(annotation_lines)
    end

    private

    def source_location
      @source_location ||= @controller_class.instance_method(@action_name).source_location
    rescue NameError
      nil
    end

    def collect_annotation_lines(lines, action_line)
      result = []
      idx = action_line - 2

      while idx >= 0
        line = lines[idx].strip
        break unless line.start_with?('#')
        result.unshift(line)
        idx -= 1
      end

      result
    end

    def parse_annotations(lines)
      data = {}

      lines.each do |line|
        if (m = line.match(PARAM_PATTERN))
          data[:params] = parse_param_list(m[1])
        elsif (m = line.match(DESC_PATTERN))
          data[:desc] = m[1].strip
        elsif (m = line.match(AUTH_PATTERN))
          data[:auth] = m[1] == 'true'
        elsif (m = line.match(BODY_PATTERN))
          data[:body] = parse_param_list(m[1])
        end
      end

      data
    end

    def parse_param_list(raw)
      raw.gsub(/[\[\]{}\s]/, '').split(',').map(&:strip).reject(&:empty?).map { |p| p.delete_prefix(':').to_sym }
    end
  end
end
