# frozen_string_literal: true

require "spec_helper"
require "json"
require "tmpdir"
require "fileutils"
require "captive_stack_detector"

RSpec.describe CaptiveStackDetector::PhpStackDetector do
  def detect(files)
    Dir.mktmpdir do |dir|
      files.each do |path, content|
        target = File.join(dir, path)
        FileUtils.mkdir_p(File.dirname(target))
        File.write(target, content)
      end
      CaptiveStackDetector.detect(local_path: dir)
    end
  end

  def composer(**required) = JSON.generate(require: required.transform_keys(&:to_s))

  def refusal(files)
    detect(files)
  rescue CaptiveStackDetector::UnsupportedStack => e
    e.reason
  end

  let(:laravel) do
    { "composer.json" => composer("php": "^8.2", "laravel/framework": "^12.0"), "public/index.php" => "<?php" }
  end
  let(:symfony) do
    { "composer.json" => composer("php": ">=8.2", "symfony/framework-bundle": "7.3.*"), "public/index.php" => "<?php" }
  end

  describe "la stack" do
    it "reconnaît Laravel malgré le package.json de ses assets" do
      assets = JSON.generate(scripts: { build: "vite build" }, devDependencies: { vite: "7.0.0" }, engines: { node: "22" })
      result = detect(laravel.merge("package.json" => assets))

      expect(result).to have_attributes(type: "php", subtype: "laravel", public_env_prefix: "VITE_")
      expect(result.runtime).to have_attributes(php: "8.5", node: "22", ruby: nil)
    end

    it "reconnaît Symfony" do
      expect(detect(symfony)).to have_attributes(type: "php", subtype: "symfony", public_env_prefix: nil, worker: nil)
    end

    it "reconnaît PHP sans framework ni Composer" do
      result = detect("index.php" => "<?php phpinfo();", "index.html" => "x")

      expect(result).to have_attributes(type: "php", subtype: nil, php_extensions: [], env_vars: {})
      expect(result.runtime).to have_attributes(php: "8.5", node: nil)
    end

    it "laisse à Node un projet dont le composer.json n'est que de l'outillage" do
      files = { "composer.json" => composer, "package.json" => JSON.generate(scripts: { build: "vite build" }) }

      expect(detect(files).type).to eq("node")
    end

    it "laisse un Gemfile décider" do
      expect(refusal(laravel.merge("Gemfile" => "gem 'capistrano'"))).to eq(:no_rails)
    end
  end

  describe "les refus" do
    it "nomme un composer.json sans index.php" do
      expect(refusal("composer.json" => composer)).to eq(:no_php_entry)
    end

    it "nomme WordPress" do
      expect(refusal("index.php" => "<?php", "wp-load.php" => "<?php")).to eq(:wordpress)
    end

    it "nomme une version de PHP qui n'est plus maintenue" do
      expect(refusal(laravel.merge("composer.json" => composer(php: "^7.4")))).to eq(:php_version)
    end

    it "nomme comme monorepo une app PHP dans un sous-dossier" do
      expect(refusal("api/composer.json" => composer)).to eq(:monorepo)
    end
  end

  describe "la version et les extensions" do
    it "tient compte des dépendances verrouillées, sans celles de développement" do
      lock = { packages: [ { require: { php: "~8.3.0 || ~8.4.0", "ext-intl": "*" } }, { name: "sans-require" }, { require: [] } ],
               "packages-dev": [ { require: { php: "~8.3.0", "ext-xdebug": "*" } } ], }
      result = detect(symfony.merge("composer.lock" => JSON.generate(lock)))

      expect(result.runtime.php).to eq("8.4")
      expect(result.php_extensions).to eq(%w[intl])
    end

    it "suit .php-version et .tool-versions" do
      expect(detect(symfony.merge(".php-version" => "8.3\n")).runtime.php).to eq("8.3")
      expect(detect(symfony.merge(".tool-versions" => "nodejs 22.1.0\nphp 8.4.2\n")).runtime.php).to eq("8.4")
    end

    it "détecte malgré un composer.json illisible" do
      expect(detect("composer.json" => "{", "index.php" => "<?php")).to have_attributes(type: "php", subtype: nil)
    end
  end

  describe "la base de données" do
    {
      "DB_CONNECTION=mysql"                                     => "mariadb",
      "DB_CONNECTION=mariadb"                                   => "mariadb",
      "DB_CONNECTION=pgsql"                                     => "postgres",
      "DB_CONNECTION=sqlite\n# DB_CONNECTION=mysql"              => nil,
      "# DATABASE_URL=\"mysql://x\"\nDATABASE_URL=\"postgresql://app:pass@h/app\"" => "postgres",
      "DATABASE_URL=pdo-mysql://h/app"                          => "mariadb",
    }.each do |configuration, engine|
      it "lit #{configuration.lines.last.inspect} comme #{engine.inspect}" do
        expect(detect(laravel.merge(".env.example" => configuration)).services.database).to eq(engine)
      end
    end

    it "lit le moteur dans le .env versionné de Symfony" do
      expect(detect(symfony.merge(".env" => "DATABASE_URL='mysql://h/app'")).services.database).to eq("mariadb")
    end

    it "se fie à défaut à l'extension exigée" do
      files = { "index.php" => "<?php" }
      expect(detect(files.merge("composer.json" => composer("ext-pdo_mysql": "*"))).services.database).to eq("mariadb")
      expect(detect(files.merge("composer.json" => composer("ext-pgsql": "*"))).services.database).to eq("postgres")
    end

    {
      "new mysqli($h, $u, $p);"     => "mariadb",
      "mysqli_connect($h);"         => "mariadb",
      "new PDO('mysql:host=db');"   => "mariadb",
      "new PDO(\"pgsql:host=db\");" => "postgres",
      "pg_connect($dsn);"           => "postgres",
      "echo 'mysql';"               => nil,
    }.each do |code, engine|
      it "lit #{code} comme #{engine.inspect} sans framework" do
        files = { "index.php" => "<?php", "src/db.php" => "<?php #{code}", "vendor/a.php" => "new mysqli(); pg_connect();" }
        expect(detect(files).services.database).to eq(engine)
      end
    end

    it "ne lit que les 50 fichiers les moins profonds" do
      files = (1..50).to_h { |i| [ "a/#{i}.php", "<?php" ] }.merge("index.php" => "<?php")
      expect(detect(files.merge("a/b/db.php" => "new mysqli();")).services.database).to be_nil
      expect(detect(files.merge("db.php" => "new mysqli();")).services.database).to eq("mariadb")
    end

    it "ne fouille pas le code d'un framework" do
      expect(detect(laravel.merge("config/database.php" => "'mysql:'")).services.database).to be_nil
    end
  end

  describe "Redis et worker" do
    it "lance Horizon, qui suppose Redis" do
      result = detect(laravel.merge("composer.json" => composer("laravel/framework": "^12.0", "laravel/horizon": "^5.0")))

      expect(result.services.queue).to eq("redis")
      expect(result.worker.command).to eq("php artisan horizon")
    end

    it "préfère la ligne worker du Procfile" do
      result = detect(symfony.merge("Procfile" => "worker: php bin/console messenger:consume async"))

      expect(result.worker.command).to eq("php bin/console messenger:consume async")
      expect(result.services.queue).to be_nil
    end
  end

  it "lit un modèle aux fins de ligne Windows" do
    expect(detect(laravel.merge(".env.example" => "APP_DEBUG=true\r\nSTRIPE_SECRET=\r\n")).env_vars.keys).to eq(%w[STRIPE_SECRET])
  end

  it "ne demande que les variables laissées vides, hors celles de la plateforme" do
    template = "APP_KEY=\nAPP_DEBUG=true\nDB_PASSWORD=\nREDIS_PASSWORD=null\nSTRIPE_SECRET=\nMAIL_USERNAME=null\nAWS_BUCKET=\"\" # S3\n"

    expect(detect(laravel.merge(".env.example" => template)).env_vars)
      .to eq("STRIPE_SECRET" => "placeholder", "AWS_BUCKET" => "placeholder")
  end
end
