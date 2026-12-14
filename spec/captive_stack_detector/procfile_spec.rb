# frozen_string_literal: true

require "spec_helper"
require "captive_stack_detector/procfile"

RSpec.describe CaptiveStackDetector::Procfile do
  it "retourne la commande du process worker" do
    expect(described_class.worker("web: bin/rails s\nworker:  bundle exec sidekiq \n")).to eq("bundle exec sidekiq")
  end

  it "retourne nil sans process worker ni Procfile" do
    expect(described_class.worker("web: bin/rails s\n")).to be_nil
    expect(described_class.worker(nil)).to be_nil
  end
end
