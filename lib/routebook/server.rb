require 'json'
require 'net/http'
require 'uri'
require 'routebook/http_parser'

module Routebook
  class Server
    CONTENT_JSON = { 'Content-Type' => 'application/json' }.freeze
    CONTENT_HTML = { 'Content-Type' => 'text/html; charset=utf-8' }.freeze

    def call(env)
      request = Rack::Request.new(env)

      case [request.request_method, request.path_info]
      when ['GET', '/']
        serve_ui
      when ['GET', '/api/collections']
        serve_collections
      when ['GET', '/api/environments']
        serve_environments
      when ['POST', '/api/proxy']
        proxy_request(request)
      else
        [404, CONTENT_JSON, [{ error: 'Not found' }.to_json]]
      end
    rescue => e
      [500, CONTENT_JSON, [{ error: e.message }.to_json]]
    end

    private

    def serve_ui
      html_path = File.join(__dir__, 'assets', 'index.html')
      if File.exist?(html_path)
        [200, CONTENT_HTML, [File.read(html_path)]]
      else
        [404, CONTENT_HTML, ['<h1>UI not found</h1>']]
      end
    end

    def serve_collections
      parser = HttpParser.new
      collections = parser.parse_all
      [200, CONTENT_JSON, [collections.to_json]]
    end

    def serve_environments
      parser = HttpParser.new
      envs = parser.parse_environments
      [200, CONTENT_JSON, [envs.to_json]]
    end

    def proxy_request(request)
      body = JSON.parse(request.body.read)
      method = body['method']&.upcase || 'GET'
      url = body['url']
      headers = body['headers'] || {}
      req_body = body['body']

      return [400, CONTENT_JSON, [{ error: 'Missing url' }.to_json]] unless url

      uri = URI.parse(url)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == 'https'
      http.open_timeout = 10
      http.read_timeout = 30

      http_request = build_net_request(method, uri, headers, req_body)

      start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      response = http.request(http_request)
      elapsed_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - start_time) * 1000).round

      response_headers = {}
      response.each_header { |k, v| response_headers[k] = v }

      result = {
        status: response.code.to_i,
        status_text: response.message,
        headers: response_headers,
        body: response.body,
        elapsed_ms: elapsed_ms
      }

      [200, CONTENT_JSON, [result.to_json]]
    rescue Net::OpenTimeout, Net::ReadTimeout => e
      [200, CONTENT_JSON, [{ status: 0, status_text: 'Timeout', headers: {}, body: e.message, elapsed_ms: 0 }.to_json]]
    rescue => e
      [200, CONTENT_JSON, [{ status: 0, status_text: 'Error', headers: {}, body: e.message, elapsed_ms: 0 }.to_json]]
    end

    def build_net_request(method, uri, headers, body)
      path = uri.request_uri
      req = case method
            when 'GET'    then Net::HTTP::Get.new(path)
            when 'POST'   then Net::HTTP::Post.new(path)
            when 'PUT'    then Net::HTTP::Put.new(path)
            when 'PATCH'  then Net::HTTP::Patch.new(path)
            when 'DELETE' then Net::HTTP::Delete.new(path)
            when 'HEAD'   then Net::HTTP::Head.new(path)
            else Net::HTTP::Get.new(path)
            end

      headers.each { |k, v| req[k] = v }
      req.body = body if body && !body.empty?
      req
    end
  end
end
