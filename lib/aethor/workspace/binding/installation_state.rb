# frozen_string_literal: true

require "fileutils"
require "securerandom"
require "time"
require "yaml"

require_relative "../../support/xdg_home"
require_relative "installation_errors"

module Aethor
  module Workspace
    module Binding
      # Persists the single Community installation → ProductRoot binding.
      #
      # State lives under XDG state home (not ProductRoot, not the gem install).
      # Reads fail closed on malformed, inaccessible, or unsupported content.
      # Writes are flock-serialized and replaced atomically.
      class InstallationState
        SCHEMA_VERSION = 1
        STATE_BASENAME = "community-installation.yml"
        LOCK_BASENAME = "community-installation.lock"

        # Immutable view of a persisted binding.
        Binding = Data.define(:schema_version, :product_root, :bound_at)

        class << self
          # @yield
          # @return [Object] block result
          def with_lock(&)
            new.with_lock(&)
          end

          # @return [Binding, nil]
          # @raise [InstallationError]
          def read
            new.read
          end

          # @return [String, nil] the bound product root, or +nil+ when unbound
          # @raise [InstallationError]
          def bound_root
            read&.product_root
          end

          # @param product_root [String]
          # @param bound_at [Time, String, nil]
          # @return [Binding]
          # @raise [InstallationError]
          def write(product_root, bound_at: nil)
            new.write(product_root, bound_at:)
          end

          # @return [String]
          def state_path
            new.state_path
          end

          # @return [String]
          def lock_path
            new.lock_path
          end

          # @return [String]
          def state_home
            new.state_home
          end
        end

        # @param location [StateLocation]
        def initialize(location: StateLocation.new)
          @location = location
        end

        # @yield
        # @return [Object]
        def with_lock
          location.ensure_directory
          File.open(lock_path, File::RDWR | File::CREAT, 0o600) do |file|
            file.flock(File::LOCK_EX)
            yield
          ensure
            file.flock(File::LOCK_UN)
          end
        end

        # @return [Binding, nil]
        # @raise [InstallationError]
        def read
          return unless File.exist?(state_path)
          raise inaccessible_error("read") unless File.file?(state_path)

          StateParser.new(state_path, File.read(state_path)).call
        rescue Errno::EACCES, Errno::EPERM, Errno::EIO, Errno::ENOENT => error
          raise InstallationError, ["Community installation state inaccessible at #{state_path}: #{error.message}"]
        end

        # @param product_root [String]
        # @param bound_at [Time, String, nil]
        # @return [Binding]
        # @raise [InstallationError]
        def write(product_root, bound_at: nil)
          binding = Binding.new(
            schema_version: SCHEMA_VERSION,
            product_root: product_root.to_s,
            bound_at: Timestamp.normalize(bound_at),
          )
          location.ensure_directory
          AtomicWriter.new(state_path).write(YAML.dump(binding.to_h.transform_keys(&:to_s)))
          binding
        end

        # @return [String]
        def state_path
          File.join(location.directory, STATE_BASENAME)
        end

        # @return [String]
        def lock_path
          File.join(location.directory, LOCK_BASENAME)
        end

        # @return [String]
        def state_home
          location.state_home
        end

        private

        attr_reader :location

        def inaccessible_error(action)
          InstallationError.new(["Community installation state inaccessible (cannot #{action}) at #{state_path}"])
        end

        # Resolves the per-user state directory ({Support::XdgHome#state_dir}) and prepares it.
        class StateLocation
          # @param env [#[]]
          def initialize(env: ENV)
            @env = env
          end

          # @return [String] base directory holding +aethor/+
          def state_home
            File.dirname(directory)
          end

          # @return [String]
          def directory
            Support::XdgHome.new(env: @env).state_dir
          end

          # @return [void]
          # @raise [InstallationError]
          def ensure_directory
            dir = directory
            FileUtils.mkdir_p(dir, mode: 0o700)
            File.chmod(0o700, dir)
          rescue Errno::EACCES, Errno::EPERM, Errno::EROFS => error
            raise InstallationError,
              ["Community installation state directory inaccessible at #{dir}: #{error.message}"]
          end
        end

        # Normalizes persisted +bound_at+ values.
        module Timestamp
          module_function

          # @param value [Time, String, nil]
          # @return [String]
          def normalize(value)
            return value.utc.iso8601 if value.is_a?(Time)

            stripped = value.to_s.strip
            stripped.empty? ? Time.now.utc.iso8601 : stripped
          end
        end

        # Replaces a file atomically via a same-directory temporary file.
        class AtomicWriter
          # @param path [String]
          def initialize(path)
            @path = path
            @temporary = File.join(
              File.dirname(path),
              ".#{File.basename(path)}.#{Process.pid}.#{SecureRandom.hex(4)}.tmp",
            )
          end

          # @param content [String]
          # @return [void]
          def write(content)
            write_temporary(content)
            File.chmod(0o600, @temporary)
            File.rename(@temporary, @path)
            File.chmod(0o600, @path)
          ensure
            FileUtils.rm_f(@temporary)
          end

          private

          def write_temporary(content)
            File.write(@temporary, content, perm: 0o600)
            File.open(@temporary, File::RDWR, &:fsync)
          end
        end

        # Validates persisted YAML and builds a {Binding}; fails closed on any defect.
        class StateParser
          # @param path [String]
          # @param raw [String]
          def initialize(path, raw)
            @path = path
            @raw = raw
          end

          # @return [Binding]
          # @raise [InstallationError]
          def call
            Binding.new(schema_version: schema_version, product_root:, bound_at:)
          rescue Psych::Exception, ArgumentError, TypeError => error
            raise InstallationError, ["Community installation state is malformed at #{@path}: #{error.message}"]
          end

          private

          def data
            @data ||= parsed
          end

          def parsed
            loaded = YAML.safe_load(@raw, permitted_classes: [], aliases: false)
            return loaded if loaded.is_a?(Hash)

            raise(InstallationError, ["Community installation state is malformed at #{@path}"])
          end

          def field(key)
            data[key] || data[key.to_sym]
          end

          def schema_version
            version = Integer(field("schema_version"))
            return version if version == SCHEMA_VERSION

            raise InstallationError, [
              "Community installation state schema_version #{version.inspect} is unsupported at #{@path} " \
                "(supported: #{SCHEMA_VERSION})",
            ]
          end

          def product_root
            root = field("product_root").to_s.strip
            fail_state("missing product_root") if root.empty?
            fail_state("product_root must be absolute") unless root.start_with?("/")

            root
          end

          def bound_at
            value = field("bound_at").to_s.strip
            fail_state("missing bound_at") if value.empty?

            value
          end

          def fail_state(problem)
            raise InstallationError, ["Community installation state #{problem} at #{@path}"]
          end
        end
      end
    end
  end
end
