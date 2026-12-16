# frozen_string_literal: true

require_relative "types"
require_relative "gemfile_analyzer"
require_relative "rails_stack_detector"
require_relative "js_stack_detector"
require_relative "php_stack_detector"
require_relative "static_site_detector"
require_relative "missing_manifest"

module CaptiveStackDetector
  # Aiguille un dépôt vers le détecteur de sa stack, d'après ses manifestes à la racine.
  class StackRouter
    def initialize(reader)
      @reader = reader
    end

    def detect
      gemfile = @reader.read("Gemfile")
      return RailsStackDetector.new(@reader, GemfileAnalyzer.new(gemfile)).detect if gemfile

      # Avant package.json : une app Laravel en a un, pour ses assets.
      php = PhpStackDetector.new(@reader)
      return php.detect if php.entry?

      package_json = @reader.read("package.json")
      static_site = StaticSiteDetector.new(@reader)
      # Un package.json sans point d'entrée (Supabase CLI, prettier…) n'est que de l'outillage :
      # un index.html présent reste servi tel quel au lieu d'un refus no_node_entry.
      js = package_json && JsStackDetector.new(@reader, package_json)
      return js.detect if js && (js.entry? || !static_site.site?)
      return static_site.detect if static_site.site?

      raise MissingManifest.error(@reader)
    end
  end
end
