# frozen_string_literal: true

require_relative "types"
require_relative "composer_manifest"
require_relative "package_json_analyzer"
require_relative "php_env_vars"
require_relative "php_database"
require_relative "php_version_detector"
require_relative "procfile"

module CaptiveStackDetector
  # Construit le Result d'une app PHP : Symfony, Laravel, ou PHP sans framework.
  class PhpStackDetector
    ENTRIES = %w[public/index.php index.php].freeze
    REDIS_PACKAGES = %w[ext-redis predis/predis laravel/horizon snc/redis-bundle].freeze

    def initialize(reader)
      @reader = reader
    end

    def entry? = ENTRIES.any? { |entry| @reader.read(entry) }

    def detect
      # WordPress écrit ses médias et ses extensions dans son dossier, perdu à chaque déploiement.
      raise UnsupportedStack, :wordpress if @reader.read("wp-load.php")

      Result.new(
        type: "php", subtype: manifest.framework, services:, worker:, runtime:, system_packages: [],
        env_vars: PhpEnvVars.detect(@reader),
        public_env_prefix: package_json && PackageJsonAnalyzer.new(package_json).public_env_prefix,
        php_extensions: manifest.extensions,
      )
    end

    private

    def services
      queue = manifest.require?(*REDIS_PACKAGES) ? "redis" : nil
      Services.new(database: PhpDatabase.new(@reader, manifest).detect, queue:, backend: nil)
    end

    def runtime
      Runtime.new(node: package_json && @reader.node_version, php: PhpVersionDetector.new(@reader, manifest).detect)
    end

    def worker
      command = Procfile.worker(@reader.read("Procfile"))
      command ||= "php artisan horizon" if manifest.require?("laravel/horizon")
      Worker.for(command)
    end

    def manifest = @manifest ||= ComposerManifest.new(@reader)

    def package_json = @package_json ||= @reader.read("package.json")
  end
end
