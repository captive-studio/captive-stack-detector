# frozen_string_literal: true

require "forwardable"
require_relative "file_content_parser"
require_relative "github_api_client"

module CaptiveStackDetector
  # Lit un dépôt par l'API GitHub, sans le cloner.
  class GithubFileReader
    extend Forwardable

    def_delegators :@parser, :ruby_version, :node_version, :env_vars
    def_delegators :@client, :list

    def initialize(token, repo)
      @client = GithubApiClient.new(token, repo)
      @parser = FileContentParser.new(self)
    end

    def read(filename)
      @client.fetch(filename)
    end
  end
end
