# frozen_string_literal: true

module Grape
  class Entity
    module Delegator
      class Base
        attr_reader :object

        def initialize(object)
          @object = object
        end

        def delegatable?(_attribute)
          true
        end

        def accepts_options?
          # LLM: delegate's arity is constant per delegator class, so compute it once
          # instead of allocating a Method on every field lookup.
          @accepts_options ||= method(:delegate).arity != 1
        end
      end
    end
  end
end
