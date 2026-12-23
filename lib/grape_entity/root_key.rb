# frozen_string_literal: true

require 'active_support/core_ext/class/attribute_accessors'
require 'active_support/deprecation'

module Grape
  class Entity
    # Process-wide. The default (nil) preserves String keys and warns.
    # Set to true for Symbol keys or false to keep Strings without warning.
    cattr_accessor :symbolize_root_keys, instance_reader: false, instance_writer: false

    DEPRECATOR = if ActiveSupport::Deprecation.respond_to?(:new)
                   ActiveSupport::Deprecation.new('2.0', 'Grape Entity')
                 else
                   ActiveSupport::Deprecation.dup # Active Support 3.x uses a module
                 end
    ROOT_WARNING_LIMIT = 32
    private_constant :DEPRECATOR, :ROOT_WARNING_LIMIT

    class << self
      def deprecator
        DEPRECATOR
      end

      private

      def normalize_root_key(key)
        return key if key.is_a?(Symbol)

        symbolize = symbolize_root_keys
        return key.to_sym if symbolize && key.respond_to?(:to_sym)

        warn_string_root(key) if symbolize.nil? && key.is_a?(String)
        key
      end

      def warn_string_root(key)
        @warned_root_keys ||= {}
        return if @warned_root_keys.key?(key) || deprecator.silenced

        # Skip warn_string_root, normalize_root_key and represent.
        callstack = ActiveSupport::VERSION::MAJOR < 5 ? caller(3) : caller_locations(3)
        deprecator.warn(
          "`#{self}` returns the String root key #{key.inspect} from `represent`. " \
          'Root keys become Symbols in 2.0. Set `Grape::Entity.symbolize_root_keys = true` to opt in now, ' \
          'or `= false` to keep Strings.',
          callstack
        )

        # Record the key only after warn returns. Under :raise it throws, and the key
        # must stay unrecorded so the next call throws again instead of going quiet.
        # A Hash snapshots String keys. Bound dynamic overrides on the entity itself
        # so warning history can be collected when the class is reloaded.
        @warned_root_keys[key.to_s] = true
        @warned_root_keys.shift if @warned_root_keys.size > ROOT_WARNING_LIMIT
      end
    end
  end
end
