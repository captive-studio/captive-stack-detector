# frozen_string_literal: true

require "json"

module CaptiveStackDetector
  # Le format de composer.json et composer.lock, lu avec tolérance.
  module ComposerFiles
    # Les `require` de l'app d'abord, puis ceux de chaque dépendance verrouillée : { "paquet" => contrainte }.
    def self.requirements(reader)
      locked = parse(reader.read("composer.lock"))["packages"]
      # PHP écrit un objet vide `[]`.
      [ parse(reader.read("composer.json")), *locked ].map { |package| Hash.try_convert(package["require"]) || {} }
    end

    # Illisible, il ne dit rien ; `composer install` nommera l'erreur au build.
    def self.parse(content)
      Hash.try_convert(JSON.parse(content.to_s)) || {}
    rescue JSON::ParserError
      {}
    end
    private_class_method :parse
  end
end
