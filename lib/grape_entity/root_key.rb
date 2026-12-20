# frozen_string_literal: true

module Grape
  class Entity
    # Controls the type of the root key in the Hash returned by +represent+. Set it on
    # +Grape::Entity+ (a write from a subclass changes the same, process-wide setting).
    #
    # * +nil+ (default): the key is returned as declared. A String root prints a one-time
    #   deprecation warning, because the key will become a Symbol in 2.0.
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

    # @api private
    module RootKey
      class << self
        attr_accessor :symbolize

        def normalize(key, entity)
          return key if key.is_a?(Symbol)
          return key.respond_to?(:to_sym) ? key.to_sym : key if @symbolize

          warn_once(key, entity) if @symbolize.nil? && !@warned && key.is_a?(String)
          key
        end

        def reset_warning!
          @warned = false
        end

        private

        def warn_once(key, entity)
          @warned = true
          warn "DEPRECATED grape-entity: `#{entity}` returns the String root key '#{key}' from `represent`. " \
               'Root keys become Symbols in 2.0. Set `Grape::Entity.symbolize_root_keys = true` to opt in now, ' \
               'or `= false` to keep Strings and silence this warning (shown once per process).'
        end
      end
    end
  end
end
