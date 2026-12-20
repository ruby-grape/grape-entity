# frozen_string_literal: true

require 'set'

module Grape
  class Entity
    # Controls the type of the root key in the Hash returned by +represent+. Set it on
    # +Grape::Entity+ (a write from a subclass changes the same, process-wide setting).
    #
    # * +nil+ (default): the key is returned as declared. A String root prints a warning
    #   once per entity and root key, because the key will become a Symbol in 2.0.
    # * +true+: the key is always a Symbol, whether it is declared as a String or a Symbol.
    # * +false+: the key is returned as declared, without the warning.
    #
    # Use exactly +true+, +false+ or +nil+; any other value counts as +true+.
    def self.symbolize_root_keys
      RootKey.symbolize
    end

    def self.symbolize_root_keys=(value)
      RootKey.symbolize = value
    end

    # The deprecator used for the String root key warning. Apps can route it, silence
    # it or make it raise, like Grape's own deprecator (+Grape.deprecator+).
    #
    #   Grape::Entity.deprecator.behavior = :raise
    #   Grape::Entity.deprecator.silence { ... }
    def self.deprecator
      RootKey::DEPRECATOR
    end

    # @api private
    module RootKey
      DEPRECATOR = ActiveSupport::Deprecation.new('2.0', 'Grape Entity')
      LIB_DIR = "#{File.expand_path('..', __dir__)}/".freeze

      class << self
        attr_accessor :symbolize

        def normalize(key, entity)
          return key if key.is_a?(Symbol)
          return key.respond_to?(:to_sym) ? key.to_sym : key if @symbolize

          warn_once(key, entity) if @symbolize.nil? && key.is_a?(String)
          key
        end

        def reset_warning!
          @warned = Set.new
        end

        private

        # Warns once per entity and root key. The pair is recorded before the
        # deprecator runs, so a warning that raises or is silenced is not repeated.
        def warn_once(key, entity)
          @warned ||= Set.new
          return unless @warned.add?([entity, key])

          DEPRECATOR.warn(
            "`#{entity}` returns the String root key '#{key}' from `represent`. " \
            'Root keys become Symbols in 2.0. Set `Grape::Entity.symbolize_root_keys = true` to opt in now, ' \
            'or `= false` to keep Strings and silence this warning (shown once per entity and root key).',
            caller_locations.reject { |location| location.path.start_with?(LIB_DIR) }
          )
        end
      end
    end
  end
end
