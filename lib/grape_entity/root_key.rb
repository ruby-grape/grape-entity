# frozen_string_literal: true

module Grape
  class Entity
    class << self
      # Controls the type of the root key in the Hash returned by +represent+.
      #
      # * +nil+ (default): the key is returned as declared. A String root prints a one-time
      #   deprecation warning, because the key will become a Symbol in 2.0.
      # * +true+: the key is always a Symbol, whether it is declared as a String or a Symbol.
      # * +false+: the key is returned as declared, without the warning.
      attr_accessor :symbolize_root_keys
    end

    # @api private
    module RootKey
      WARNING = 'DEPRECATED grape-entity: the root key returned by `represent` stays a String when it is declared ' \
                'as a String, and becomes a Symbol in 2.0. Set `Grape::Entity.symbolize_root_keys = true` to ' \
                'opt in now, or `= false` to keep Strings and silence this warning.'

      def self.normalize(key)
        setting = Entity.symbolize_root_keys
        return key.respond_to?(:to_sym) ? key.to_sym : key if setting

        warn_once if setting.nil? && key.is_a?(String)
        key
      end

      def self.warn_once
        return if @warned

        @warned = true
        warn WARNING
      end
    end
  end
end
