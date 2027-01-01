# frozen_string_literal: true

module Grape
  class Entity
    module Exposure
      class RepresentExposure < Base
        attr_reader :using_class_name, :subexposure

        def setup(using_class_name, subexposure)
          @using_class = nil
          @using_class_name = using_class_name
          @subexposure = subexposure
        end

        def dup_args
          [*super, using_class_name, subexposure]
        end

        def ==(other)
          super &&
            @using_class_name == other.using_class_name &&
            @subexposure == other.subexposure
        end

        def value(entity, options)
          new_options = options.for_nesting(key(entity))
          using_class.represent(@subexposure.value(entity, options), new_options)
        end

        def valid?(entity)
          @subexposure.valid? entity
        end

        def using_class
          @using_class ||= if @using_class_name.respond_to? :constantize
                             @using_class_name.constantize
                           else
                             @using_class_name
                           end
        end

        protected

        def serialize_value(partial_output)
          serialized = super
          # A represented entity can be nonblank but serialize to nil.
          if serialized.nil? && !for_merge && partial_output.respond_to?(:serializable_hash) &&
             !@default_value.nil? && !partial_output.equal?(@default_value)
            super(@default_value)
          else
            serialized
          end
        end

        private

        def using_options_for(options)
          options.for_nesting(key)
        end
      end
    end
  end
end
