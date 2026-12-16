# frozen_string_literal: true

require "spec_helper"
require "captive_stack_detector/composer_files"

RSpec.describe CaptiveStackDetector::ComposerFiles do
  def requirements(files) = described_class.requirements(double("reader").tap { |r| allow(r).to receive(:read) { |name| files[name] } })

  it "rend les require de l'app, puis ceux de chaque dépendance verrouillée" do
    files = { "composer.json" => '{"require":{"php":"^8.3"}}', "composer.lock" => '{"packages":[{"require":{"ext-gd":"*"}},{"require":[]}]}' }

    expect(requirements(files)).to eq([ { "php" => "^8.3" }, { "ext-gd" => "*" }, {} ])
  end

  it "ne dit rien d'un fichier absent ou illisible" do
    expect(requirements("composer.json" => "{oups")).to eq([ {} ])
  end
end
