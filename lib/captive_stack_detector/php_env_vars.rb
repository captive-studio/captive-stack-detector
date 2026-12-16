# frozen_string_literal: true

require_relative "env_template_scanner"

module CaptiveStackDetector
  # Les variables qu'un modèle d'environnement laisse vides. Celles qui y ont une valeur ont déjà
  # un défaut : demandées elles aussi, `APP_DEBUG` ou `MAIL_PORT` vaudraient « placeholder ».
  module PhpEnvVars
    EMPTY = /^[ \t]*([A-Z_][A-Z0-9_]*)[ \t]*=[ \t]*(?:""|'')?[ \t]*(?:#.*)?\r?$/
    # Posées par la plateforme : secret de l'app et accès aux services.
    PROVIDED = /\A(?:APP_KEY|APP_SECRET|APP_URL|DATABASE_URL|DB_\w+|REDIS_\w+)\z/

    def self.detect(reader)
      template = EnvTemplateScanner::FILES.lazy.filter_map { |path| reader.read(path) }.first.to_s
      template.scan(EMPTY).flatten.grep_v(PROVIDED).to_h { |key| [ key, "placeholder" ] }
    end
  end
end
