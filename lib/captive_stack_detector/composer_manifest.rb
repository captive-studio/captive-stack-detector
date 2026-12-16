# frozen_string_literal: true

require_relative "composer_files"

module CaptiveStackDetector
  # Ce que composer.json et composer.lock exigent en production. Sans composer.json, rien.
  class ComposerManifest
    FRAMEWORKS = { "symfony" => "symfony/framework-bundle", "laravel" => "laravel/framework" }.freeze

    def initialize(reader)
      @requirements = ComposerFiles.requirements(reader)
      @direct       = @requirements.first
    end

    def require?(*packages) = packages.any? { |package| @direct.key?(package) }

    def framework = FRAMEWORKS.find { |_, package| require?(package) }&.first

    def php_constraints = @requirements.filter_map { |required| required["php"] }

    # Extensions demandées par l'app et par ses dépendances verrouillées, sans leur préfixe `ext-`.
    def extensions
      @requirements.flat_map(&:keys).filter_map { |name| name[/\Aext-(.+)\z/, 1] }.uniq.sort
    end
  end
end
