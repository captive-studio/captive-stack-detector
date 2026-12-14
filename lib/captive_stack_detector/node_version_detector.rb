# frozen_string_literal: true

require "json"

module CaptiveStackDetector
  class NodeVersionDetector
    def initialize(reader)
      @reader = reader
    end

    # Une source présente mais sans version (.tool-versions sans ligne nodejs, .nvmrc vide)
    # passe à la suivante.
    def detect
      from_nvmrc || from_tool_versions || from_package_json
    end

    private

    def from_nvmrc
      @reader.read(".nvmrc")&.strip&.sub(/^v/, "")&.[](/\A\d+/)
    end

    def from_tool_versions
      @reader.read(".tool-versions")&.[](/^nodejs\s+(\d+)/, 1)
    end

    def from_package_json
      pkg = @reader.read("package.json")
      pkg && JSON.parse(pkg).dig("engines", "node")&.[](/\d+/)
    end
  end
end
