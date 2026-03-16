module Routebook
  class Config
    attr_accessor :output_dir, :base_url_var, :auth_header, :environments, :ignored_controllers

    def initialize
      @output_dir = 'requests'
      @base_url_var = '{{base_url}}'
      @auth_header = 'Authorization: Bearer {{token}}'
      @environments = { local: 'http://localhost:3000', staging: 'https://staging.example.com' }
      @ignored_controllers = %w[rails/health application]
    end
  end

  def self.config
    @config ||= Config.new
  end

  def self.configure
    yield config
  end
end
