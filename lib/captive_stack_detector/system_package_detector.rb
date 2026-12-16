# frozen_string_literal: true

require_relative "aptfile_parser"
require_relative "gem_package_map"
require_relative "system_package_log"

module CaptiveStackDetector
  # Paquets APT à installer dans l'image : ceux qu'exigent les gems du Gemfile/Gemfile.lock, plus l'Aptfile.
  class SystemPackageDetector
    def initialize(gemfile:, aptfile:, lockfile: nil)
      @gem_sources = [ gemfile, lockfile ]
      @aptfile = aptfile.to_s
    end

    def packages
      (from_gemfile + from_aptfile).uniq.tap { |packages| SystemPackageLog.total(packages) }
    end

    private

    def from_gemfile
      GemPackageMap.matches(*@gem_sources).flat_map { |gem, packages| packages.tap { SystemPackageLog.gem(gem, packages) } }
    end

    def from_aptfile
      AptfileParser.parse(@aptfile).each { |package| SystemPackageLog.aptfile(package) }
    end
  end
end
