# frozen_string_literal: true

require "aethor/pipeline/runtime/port_conflicts"

RSpec.describe Aethor::Pipeline::Runtime::PortConflicts do
  include TmpRoot

  let(:compose_file) { File.join(root, "compose.yml") }
  let(:ps_output) { "workspace-traefik-1\t0.0.0.0:80->80/tcp, [::]:80->80/tcp, 0.0.0.0:443->443/tcp\n" }
  let(:ps) { Aethor::Support::ProcessRunner::CaptureResult.new(success: true, stdout: ps_output, stderr: "") }

  before do
    allow(Aethor::Support::ProcessRunner).to receive(:capture).and_return(ps)
  end

  describe ".of" do
    subject(:conflicts) { described_class.of(compose_file, cli_name: "docker") }

    context "when another project publishes a port of the file" do
      before do
        File.write(compose_file, "name: edge\nservices:\n  proxy:\n    ports: ['80:80']\n")
      end

      it "names the port and the container" do
        expect(conflicts).to eq([described_class::Conflict.new(port: 80, container: "workspace-traefik-1")])
      end
    end

    context "when the container belongs to the file's own project" do
      before do
        File.write(compose_file, "name: workspace\nservices:\n  proxy:\n    ports: ['80:80']\n")
      end

      it { is_expected.to be_empty }
    end

    context "when the runtime fails" do
      let(:ps) { Aethor::Support::ProcessRunner::CaptureResult.new(success: false, stdout: "", stderr: "x") }

      before do
        File.write(compose_file, "name: edge\nservices:\n  proxy:\n    ports: ['80:80']\n")
      end

      it { is_expected.to be_empty }
    end

    context "when the file does not exist" do
      it { is_expected.to be_empty }
    end

    context "when the file is not YAML" do
      before do
        File.write(compose_file, "a: [")
      end

      it { is_expected.to be_empty }
    end
  end

  describe ".published" do
    let(:document) do
      {
        "services" => {
          "a" => {
            "ports" => [
              "80:80",
              "127.0.0.1:8080:80/tcp",
              5432,
              "9000-9002:9000-9002",
              {
                "published" => 443,
                "target" => 443,
              },
            ],
          },
          "b" => nil,
        },
      }
    end

    it "reads the host port of every notation and skips what has none" do
      expect(described_class.published(document)).to eq([80, 8080, 443])
    end

    it "is empty without services" do
      expect(described_class.published({})).to be_empty
    end
  end

  describe ".holder" do
    it "ignores a container that only has the port inside" do
      expect(described_class.holder("web\t0.0.0.0:8080->80/tcp", 80)).to be_nil
    end
  end
end
