# frozen_string_literal: true

module CaptiveStackDetector
  # Reconnaît les apps JS qui tournent comme un serveur Node : frameworks rendus côté
  # serveur (SSR) et serveurs HTTP (Express, Koa…).
  module SsrFrameworkDetector
    FRAMEWORKS = %w[next nuxt @sveltejs/kit @astrojs/node @tanstack/react-start @tanstack/solid-start].freeze
    SCOPES     = %w[@remix-run/].freeze
    # Lus dans dependencies seulement : en devDependencies, ils servent souvent un mock ou
    # le dev server d'une SPA qui reste statique en production.
    HTTP_SERVERS = %w[express koa fastify @nestjs/core @hapi/hapi].freeze

    def self.server?(deps, runtime_deps = {})
      FRAMEWORKS.any? { |framework| deps.key?(framework) } ||
        deps.keys.any? { |dep| SCOPES.any? { |scope| dep.start_with?(scope) } } ||
        HTTP_SERVERS.any? { |server| runtime_deps.key?(server) }
    end
  end
end
