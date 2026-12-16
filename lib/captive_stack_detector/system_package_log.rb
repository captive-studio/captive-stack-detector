# frozen_string_literal: true

module CaptiveStackDetector
  # Dit dans les logs du build d'où vient chaque paquet APT.
  module SystemPackageLog
    def self.gem(name, packages) = write("gem '#{name}' détecté → #{list(packages, "aucun paquet")}")

    def self.aptfile(package) = write("Aptfile → paquet '#{package}'")

    def self.total(packages) = write("paquets système détectés : #{list(packages, "aucun")}")

    def self.list(packages, none) = packages.any? ? packages.join(", ") : none

    def self.write(message) = $stderr.puts("[captive-stack-detector] #{message}")

    private_class_method :list, :write
  end
end
