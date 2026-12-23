# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Database::Postgres do
  it_behaves_like "a capability adapter", :database

  it { expect(described_class.display_name).to eq("PostgreSQL") }
  it { expect(described_class.routed?).to be(false) }
  it { expect(described_class.host_port).to eq(5433) }
  it { expect(described_class.maintenance_database).to eq("postgres") }
  it { expect(described_class.healthcheck_test("ana")).to eq(["CMD-SHELL", "pg_isready -U ana"]) }

  it "lists the databases with the admin user of the container" do
    expect(described_class.list_databases_command.last)
      .to eq('psql -U "$POSTGRES_USER" -d postgres -Atc "SELECT datname FROM pg_database WHERE NOT datistemplate"')
  end

  it "passes the database to drop as an argument, outside the script" do
    expect(described_class.drop_database_command("shop; echo x"))
      .to eq(["sh", "-c", 'dropdb -U "$POSTGRES_USER" --if-exists --force -- "$1"', "dropdb", "shop; echo x"])
  end

  it "builds the URL an app connects with inside the stack" do
    expect(described_class.url(user: "u", password: "p", database: "cart_development"))
      .to eq("postgres://u:p@postgres:5432/cart_development")
  end
end
