# frozen_string_literal: true

require_relative "types"

module CaptiveStackDetector
  # Le refus d'un dépôt sans manifeste racine : un monorepo (admin/, api/…) est nommé comme tel,
  # plutôt que « aucun manifeste ».
  module MissingManifest
    SUBPROJECT_MANIFEST = %r{\A([^/]+)/(?:Gemfile|package\.json|composer\.json)\z}

    def self.error(reader)
      return UnsupportedStack.new(:no_php_entry) if reader.read("composer.json")

      directories = reader.list(".").filter_map { |path| path[SUBPROJECT_MANIFEST, 1] }.uniq.sort
      return UnsupportedStack.new(:no_manifest) if directories.empty?

      UnsupportedStack.new(:monorepo, directories:)
    end
  end
end
