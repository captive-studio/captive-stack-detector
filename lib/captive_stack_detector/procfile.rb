# frozen_string_literal: true

module CaptiveStackDetector
  # Lit la commande du process worker déclarée dans un Procfile.
  module Procfile
    def self.worker(content) = content&.[](/^worker:\s*(.+)$/, 1)&.strip
  end
end
