# frozen_string_literal: true

require_relative "php_connections"

module CaptiveStackDetector
  # La base qu'attend une app PHP. Les frameworks savent parler à plusieurs moteurs : c'est la
  # configuration versionnée qui désigne le bon, à défaut l'extension exigée, puis le code.
  class PhpDatabase
    ENGINES = {
      "postgres" => /\A(?:postgres|postgresql|pgsql|pdo-pgsql|pdo_pgsql)\z/,
      "mariadb"  => /\A(?:mysql|mysql2|mariadb|mysqli|pdo-mysql|pdo_mysql)\z/,
    }.freeze
    EXTENSIONS = { "postgres" => %w[ext-pdo_pgsql ext-pgsql], "mariadb" => %w[ext-pdo_mysql ext-mysqli] }.freeze
    # Symfony versionne `.env`, ses valeurs par défaut ; seul le moteur y est lu, jamais une valeur.
    CONFIGURATIONS = %w[.env.example .env.dist .env].freeze
    CONFIGURED = /^\s*(?:DB_CONNECTION|DATABASE_URL)\s*=\s*["']?([\w-]+)/

    def initialize(reader, manifest)
      @reader   = reader
      @manifest = manifest
    end

    # Une configuration explicite fait foi, même pour un moteur sans add-on (sqlite).
    def detect
      name = configured
      name ? engine(name) : required || connected
    end

    private

    def engine(name) = ENGINES.find { |_, names| names.match?(name) }&.first

    def configured = CONFIGURATIONS.lazy.filter_map { |path| @reader.read(path)&.[](CONFIGURED, 1) }.first

    def required = EXTENSIONS.find { |_, extensions| @manifest.require?(*extensions) }&.first

    # Le code d'un framework cite tous les moteurs qu'il sait parler.
    def connected
      return if @manifest.framework

      name = PhpConnections.new(@reader).first
      name && engine(name)
    end
  end
end
