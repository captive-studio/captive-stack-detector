# frozen_string_literal: true

require_relative "js_env_files"

module CaptiveStackDetector
  # Le moteur de la première connexion à une base ouverte par le code PHP du dépôt.
  class PhpConnections
    # Chaque fichier est un appel à l'API GitHub, pendant que le client attend.
    MAX_SOURCES = 50
    CALLS = {
      "mysql" => /\bmysqli(?:_connect|_init)?\s*\(|["']mysql:/,
      "pgsql" => /\bpg_p?connect\s*\(|["']pgsql:/,
    }.freeze

    def initialize(reader)
      @reader = reader
    end

    def first = paths.lazy.filter_map { |path| engine_of(@reader.read(path).to_s) }.first

    private

    def engine_of(source) = CALLS.find { |_, call| call.match?(source) }&.first

    def paths
      sources = @reader.list(".").grep(/\.php\z/).grep_v(JsEnvFiles::EXCLUDED)
      sources.min_by(MAX_SOURCES) { |path| [ path.count("/"), path ] }
    end
  end
end
