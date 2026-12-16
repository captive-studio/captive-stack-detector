# frozen_string_literal: true

module CaptiveStackDetector
  # Le format de `.tool-versions` (asdf, mise) : une ligne `outil version` par outil.
  module ToolVersions
    FILE = ".tool-versions"

    # La version d'un outil, nil s'il n'a pas sa ligne.
    def self.version(content, tool) = content[/^#{tool}\s+(\S+)/, 1]
  end
end
