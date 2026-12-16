# frozen_string_literal: true

require "forwardable"
require_relative "file_content_parser"

module CaptiveStackDetector
  # Lit un dépôt déjà cloné sur le disque.
  class LocalFileReader
    extend Forwardable

    def_delegators :@parser, :ruby_version, :node_version, :env_vars

    def initialize(path)
      @path   = path
      @parser = FileContentParser.new(self)
    end

    def read(filename)
      full = File.join(@path, filename)
      File.read(full, encoding: "utf-8") if File.exist?(full)
    end

    # Chemins relatifs à la racine, sans `./`, comme les rend GitHub.
    def list(dir)
      files = Dir.glob("#{dir}/**/*", File::FNM_DOTMATCH, base: @path).select { |entry| File.file?(File.join(@path, entry)) }
      files.map { |entry| entry.delete_prefix("./") }.sort
    end
  end
end
