# frozen_string_literal: true

require_relative "github_file_reader"
require_relative "local_file_reader"

module CaptiveStackDetector
  class FileReader
    def self.build(local_path: nil, github_token: nil, repo: nil)
      return LocalFileReader.new(local_path) if local_path
      return GithubFileReader.new(github_token, repo) if github_token && repo

      raise ArgumentError, "local_path: ou github_token: + repo: requis"
    end
  end
end
