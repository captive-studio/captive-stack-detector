# frozen_string_literal: true

require_relative "tool_versions"

module CaptiveStackDetector
  class RubyVersionDetector
    def initialize(reader)
      @reader = reader
    end

    # Le premier fichier présent fait foi, même s'il ne dit rien de Ruby.
    def detect
      tools = @reader.read(ToolVersions::FILE)
      return ToolVersions.version(tools, "ruby") if tools

      from_ruby_version || from_gemfile
    end

    private

    def from_ruby_version
      @reader.read(".ruby-version")&.strip&.sub(/^ruby-/, "")
    end

    def from_gemfile
      @reader.read("Gemfile")&.[](/^\s*ruby\s+['"](\d+\.\d+\.\d+)['"]/, 1)
    end
  end
end
