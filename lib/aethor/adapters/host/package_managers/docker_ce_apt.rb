# frozen_string_literal: true

require "open3"

require_relative "../../../support/process_runner"

module Aethor
  module Adapters
    module Host
      module PackageManagers
        # Ensures Docker's official apt repository is configured for CE packages.
        module DockerCeApt
          PACKAGES = %w[
            docker-ce
            docker-ce-cli
            containerd.io
            docker-compose-plugin
            docker-buildx-plugin
          ].freeze
          LIST_PATH = "/etc/apt/sources.list.d/docker.list"
          KEYRING_PATH = "/etc/apt/keyrings/docker.asc"
          KEY_URL = "https://download.docker.com/linux/ubuntu/gpg"
          OS_RELEASE_PATH = "/etc/os-release"

          module_function

          # @param formula [String]
          # @return [Boolean]
          def managed?(formula)
            PACKAGES.include?(formula)
          end

          # @return [Boolean]
          def configured?
            File.file?(LIST_PATH) && File.file?(KEYRING_PATH)
          end

          # Adds the Docker CE apt repository when missing.
          #
          # @return [Boolean]
          def ensure_repo!
            return true if configured?
            return false if ubuntu_codename.to_s.empty?

            install_prereqs && install_keyring && write_source_list && apt_update
          end

          def install_prereqs
            elevate_apt("install", "-y", "--", "ca-certificates", "curl")
          end

          def install_keyring
            elevate("install", "-m", "0755", "-d", "/etc/apt/keyrings") &&
              elevate("curl", "-fsSL", KEY_URL, "-o", KEYRING_PATH) &&
              elevate("chmod", "a+r", KEYRING_PATH)
          end

          def write_source_list
            line = source_list_line
            script = "printf '%s\\n' '#{shell_escape(line)}' > #{LIST_PATH}"
            elevate("bash", "-c", script)
          end

          def apt_update
            elevate_apt("update")
          end

          def source_list_line
            [
              "deb [arch=#{dpkg_arch} signed-by=#{KEYRING_PATH}]",
              "https://download.docker.com/linux/ubuntu",
              ubuntu_codename,
              "stable",
            ].join(" ")
          end

          def ubuntu_codename
            values = parse_os_release
            first_nonempty(values["UBUNTU_CODENAME"], values["VERSION_CODENAME"])
          end

          def first_nonempty(*candidates)
            candidates.map(&:to_s).find { |value| !value.empty? }
          end
          private_class_method :first_nonempty

          def dpkg_arch
            stdout, _stderr, status = Open3.capture3("dpkg", "--print-architecture")
            return "amd64" unless status.success?

            arch = stdout.strip
            arch.empty? ? "amd64" : arch
          end

          def parse_os_release
            return {} unless File.file?(OS_RELEASE_PATH)

            File.readlines(OS_RELEASE_PATH, chomp: true).each_with_object({}) do |line, values|
              merge_os_release_line(values, line)
            end
          end

          def merge_os_release_line(values, line)
            return if line.empty? || line.start_with?("#")

            key, value = line.split("=", 2)
            return unless key && value

            values[key] = value.delete_prefix('"').delete_suffix('"')
          end
          private_class_method :merge_os_release_line

          def shell_escape(value)
            value.gsub("'", %q('"'"'))
          end

          def elevate(*args)
            Support::ProcessRunner.call_interactive("sudo", *args)
          end

          def elevate_apt(*args)
            Support::ProcessRunner.call_interactive("sudo", "apt-get", *args)
          end
        end
      end
    end
  end
end
