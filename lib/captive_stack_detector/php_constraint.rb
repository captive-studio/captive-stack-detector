# frozen_string_literal: true

module CaptiveStackDetector
  # Une contrainte de version Composer (`^8.2`, `>=8.1 <8.4`, `8.3.*`…), jugée pour une branche de
  # PHP, dont l'image porte toujours le dernier correctif.
  # https://getcomposer.org/doc/articles/versions.md
  class PhpConstraint
    LATEST = "9999"
    HYPHEN = /(\S+)\s+-\s+(\S+)/
    TERM   = /(\^|~|>=|<=|>|<|!=|=)?\s*v?(?:(\d+)(?:\.(\d+))?((?:\.\d+)*)(\.\*)?|\*)/

    def initialize(text)
      alternatives  = text.gsub(HYPHEN, '>=\1 <=\2').split(/\|\|?/)
      @alternatives = alternatives.map { |terms| terms.scan(TERM).map { |term| requirement(*term) } }
    end

    def allow?(branch)
      version = Gem::Version.new("#{branch}.#{LATEST}")
      @alternatives.any? { |terms| terms.any? && terms.all? { |term| term.satisfied_by?(version) } }
    end

    private

    # La même contrainte, dans la syntaxe de RubyGems.
    def requirement(operator, major, minor, patch, wildcard)
      return Gem::Requirement.default unless major

      bound = "#{major}.#{minor || 0}#{patch}"
      case operator
      when "^"  then Gem::Requirement.new(">= #{bound}", "< #{major.next}")
      when "~"  then Gem::Requirement.new("~> #{bound}")
      when "!=" then Gem::Requirement.new("!= #{wildcard ? "#{bound}.#{LATEST}" : bound}")
      when "<=" then Gem::Requirement.new("<= #{bound}.#{LATEST}")
      when nil, "=" then Gem::Requirement.new(minor ? "~> #{major}.#{minor}.0" : "~> #{bound}")
      else Gem::Requirement.new("#{operator} #{bound}")
      end
    end
  end
end
