# frozen_string_literal: true

require_relative "php_constraint"
require_relative "tool_versions"
require_relative "types"

module CaptiveStackDetector
  # La version de PHP la plus récente que l'app et toutes ses dépendances verrouillées acceptent.
  class PhpVersionDetector
    # Branches maintenues (https://www.php.net/supported-versions.php), la préférée d'abord. 8.2
    # n'est plus corrigée après le 31/12/2026 ; 8.6, sortie le 19/11/2026, attend ses extensions.
    SUPPORTED = %w[8.5 8.4 8.3].freeze

    def initialize(reader, manifest)
      @reader   = reader
      @manifest = manifest
    end

    def detect
      constraints = [ *@manifest.php_constraints, *pinned ].map { |text| PhpConstraint.new(text) }
      SUPPORTED.find { |branch| constraints.all? { |constraint| constraint.allow?(branch) } } or
        raise UnsupportedStack, :php_version
    end

    private

    def pinned
      tools = @reader.read(ToolVersions::FILE).to_s
      [ @reader.read(".php-version"), ToolVersions.version(tools, "php") ].compact
    end
  end
end
