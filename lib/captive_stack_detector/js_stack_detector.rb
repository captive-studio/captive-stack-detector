# frozen_string_literal: true

require_relative "../captive_stack_detector"
require_relative "package_json_analyzer"
require_relative "js_env_detector"
require_relative "procfile"

module CaptiveStackDetector
  class JsStackDetector
    def initialize(reader, package_json)
      @reader   = reader
      @analyzer = PackageJsonAnalyzer.new(package_json)
    end

    def entry? = !@analyzer.type.nil?

    def detect
      type = @analyzer.type
      raise UnsupportedStack, :no_node_entry unless type

      Result.new(
        type:            type,
        subtype:         @analyzer.subtype,
        services:        Services.new(database: @analyzer.database, queue: @analyzer.queue, backend: @analyzer.backend),
        worker:          build_worker,
        runtime:         Runtime.new(ruby: nil, node: @reader.node_version),
        env_vars:        JsEnvDetector.new(@reader).detect,
        system_packages: [],
        public_env_prefix: @analyzer.public_env_prefix,
      )
    end

    private

    def build_worker
      command = Procfile.worker(@reader.read("Procfile"))
      command ? Worker.new(command: command) : nil
    end
  end
end
