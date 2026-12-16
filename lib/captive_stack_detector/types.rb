# frozen_string_literal: true

module CaptiveStackDetector
  Services = Data.define(:database, :queue, :backend)
  Worker   = Data.define(:command) do
    # Sans commande, l'app n'a pas de worker.
    def self.for(command) = command && new(command:)
  end
  Runtime  = Data.define(:ruby, :node, :php) do
    def initialize(ruby: nil, node: nil, php: nil) = super
  end
  # Option d'add-on que la détection propose d'activer, avec sa raison lisible par le client.
  Recommendation = Data.define(:addon, :option, :reason)
  # public_env_prefix : préfixe des variables que le bundler expose au navigateur
  # (VITE_, NEXT_PUBLIC_, EXPO_PUBLIC_), nil sans bundler front (PackageJsonAnalyzer).
  Result   = Data.define(:type, :subtype, :services, :worker, :runtime, :env_vars, :system_packages,
                         :public_env_prefix, :recommendations, :php_extensions) do
    # env_vars : { "NOM" => valeur }, fusionné par captive-admin au provisionnement.
    def initialize(env_vars:, public_env_prefix: nil, recommendations: [], php_extensions: [], **)
      Hash.try_convert(env_vars) or raise ArgumentError, "env_vars doit être un Hash"
      super
    end
  end

  # reason : :no_manifest, :monorepo, :no_rails, :no_node_entry, :no_php_entry, :php_version ou
  # :wordpress, pour que l'appelant explique le refus.
  # directories : sous-dossiers porteurs d'un manifeste quand reason vaut :monorepo.
  class UnsupportedStack < StandardError
    attr_reader :reason, :directories

    def initialize(reason = nil, directories: [])
      @reason = reason
      @directories = directories
      super(reason&.to_s || "unsupported stack")
    end
  end

  # GitHub n'a pas laissé lire le dépôt, ce qui ne dit rien de sa stack. `kind` dit pourquoi,
  # pour que l'appelant l'explique : :unauthorized (jeton refusé), :rate_limited (quota épuisé),
  # :forbidden (accès refusé), :server_error (panne GitHub), :network (pas de réponse).
  class SourceUnavailable < StandardError
    attr_reader :kind, :status

    def initialize(kind = :network, status: nil, detail: nil)
      @kind   = kind
      @status = status
      super(detail || "GitHub illisible : #{kind}#{" (#{status})" if status}")
    end
  end
end
