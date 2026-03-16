require 'routebook/extractors/annotation_extractor'
require 'routebook/extractors/strong_params_extractor'

module Routebook
  class Extractor
    def initialize(config = Routebook.config)
      @config = config
    end

    def extract
      routes = collect_routes
      routes.map { |route| build_endpoint(route) }.compact
    end

    private

    def collect_routes
      Rails.application.routes.routes.select do |route|
        next false if route.name.nil? && route.defaults[:controller].nil?
        next false if internal_route?(route)
        next false if ignored_controller?(route.defaults[:controller])
        true
      end
    end

    def internal_route?(route)
      path = route.path.spec.to_s
      path.start_with?('/rails/') || path.start_with?('/cable')
    end

    def ignored_controller?(controller)
      return true if controller.nil?
      @config.ignored_controllers.any? { |ignored| controller.include?(ignored) }
    end

    def build_endpoint(route)
      controller_name = route.defaults[:controller]
      action_name = route.defaults[:action]
      http_verb = extract_verb(route)
      path = clean_path(route.path.spec.to_s)

      return nil if controller_name.nil? || action_name.nil? || http_verb.nil?

      controller_class = resolve_controller(controller_name)
      annotation_data = controller_class ? AnnotationExtractor.new(controller_class, action_name).extract : {}
      params_data = controller_class ? StrongParamsExtractor.new(controller_class, action_name).extract : {}

      params = annotation_data[:params] || params_data
      description = annotation_data[:desc]
      requires_auth = annotation_data.key?(:auth) ? annotation_data[:auth] : infer_auth(controller_class)

      {
        controller: controller_name,
        action: action_name,
        verb: http_verb,
        path: path,
        params: params,
        description: description,
        requires_auth: requires_auth
      }
    end

    def extract_verb(route)
      verb = route.verb.to_s.upcase
      return nil if verb.empty?
      verb
    end

    def clean_path(path)
      path.gsub('(.:format)', '')
    end

    def resolve_controller(controller_name)
      "#{controller_name}_controller".camelize.constantize
    rescue NameError
      nil
    end

    def infer_auth(controller_class)
      return false if controller_class.nil?
      before_actions = controller_class.try(:_process_action_callbacks)&.map(&:filter) || []
      auth_filters = %i[authenticate_user! authenticate! authenticate_api require_login verify_token]
      (before_actions & auth_filters).any?
    end
  end
end
