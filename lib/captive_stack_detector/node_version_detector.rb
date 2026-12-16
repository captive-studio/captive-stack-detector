# frozen_string_literal: true

require "json"
require_relative "tool_versions"

module CaptiveStackDetector
  # La version majeure de Node, lue dans le premier fichier présent, même s'il n'en dit rien.
  class NodeVersionDetector
    SOURCES = {
      ".nvmrc"           => ->(content) { content.strip.sub(/^v/, "").split(".").first },
      ToolVersions::FILE => ->(content) { ToolVersions.version(content, "nodejs")&.[](/\A\d+/) },
      "package.json"     => ->(content) { JSON.parse(content).dig("engines", "node")&.match(/\d+/)&.to_s },
    }.freeze

    def initialize(reader)
      @reader = reader
    end

    def detect
      SOURCES.each do |file, major|
        content = @reader.read(file)
        return major.call(content) if content
      end
      nil
    end
  end
end
