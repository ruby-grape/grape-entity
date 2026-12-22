# frozen_string_literal: true

require 'spec_helper'

describe Grape::Entity, '.symbolize_root_keys' do
  let(:string_entity) { Class.new(described_class) { root 'things', 'thing' } }
  let(:symbol_entity) { Class.new(described_class) { root :things, :thing } }

  around do |example|
    original = described_class.symbolize_root_keys
    example.run
  ensure
    described_class.symbolize_root_keys = original
  end

  context 'when unset' do
    before { described_class.symbolize_root_keys = nil }

    it 'returns the root key as declared' do
      expect { string_entity.represent(Object.new) }.to output(/DEPRECATION WARNING/).to_stderr
      expect(symbol_entity.represent(Object.new).keys).to eq [:thing]
    end

    it 'keeps a String key for a single object and a collection' do
      silence_stderr do
        expect(string_entity.represent(Object.new).keys).to eq ['thing']
        expect(string_entity.represent([Object.new]).keys).to eq ['things']
      end
    end

    it 'warns once per entity and root key, and names the setting' do
      expect { string_entity.represent(Object.new) }.to output(/symbolize_root_keys = true/).to_stderr
      expect { string_entity.represent(Object.new) }.not_to output.to_stderr
      expect { string_entity.represent([Object.new]) }.to output(/"things"/).to_stderr
      expect { string_entity.represent([Object.new]) }.not_to output.to_stderr
    end

    it 'warns separately for each entity with a String root' do
      other_entity = Class.new(described_class) { root 'things', 'thing' }
      expect { string_entity.represent(Object.new) }.to output(/thing/).to_stderr
      expect { other_entity.represent(Object.new) }.to output(/thing/).to_stderr
    end

    it 'remembers the original root if the caller changes the String' do
      key = +'old'
      expect { string_entity.represent({}, root: key) }.to output(/"old"/).to_stderr
      key.replace('new')
      expect { string_entity.represent({}, root: 'old') }.not_to output.to_stderr
      expect { string_entity.represent({}, root: key) }.to output(/"new"/).to_stderr
    end

    it 'forgets old warnings when overrides keep changing' do
      expect do
        33.times { |i| string_entity.represent({}, root: i.to_s) }
      end.to output(/"32"/).to_stderr
      expect { string_entity.represent({}, root: '32') }.not_to output.to_stderr
      expect { string_entity.represent({}, root: '0') }.to output(/"0"/).to_stderr
    end

    it 'escapes a root override in the warning without changing its encoding' do
      key = "a\nb".encode('UTF-16LE')
      expect do
        expect(symbol_entity.represent({}, root: key).keys).to eq [key]
      end.to output(/"a\\nb"/).to_stderr
    end

    it 'raises for every offending entity when the deprecator is set to raise' do
      original = Grape::Entity.deprecator.behavior
      Grape::Entity.deprecator.behavior = :raise
      other_entity = Class.new(described_class) { root 'things', 'thing' }
      expect { string_entity.represent(Object.new) }.to raise_error(ActiveSupport::DeprecationException, /symbolize_root_keys/)
      expect { other_entity.represent(Object.new) }.to raise_error(ActiveSupport::DeprecationException)
    ensure
      Grape::Entity.deprecator.behavior = original
    end

    it 'still warns after the deprecator is silenced temporarily' do
      expect do
        Grape::Entity.deprecator.silence { string_entity.represent(Object.new) }
      end.not_to output.to_stderr
      expect { string_entity.represent(Object.new) }.to output(/"thing"/).to_stderr
    end

    it 'does not warn for Symbol roots, a disabled root or an entity without a root' do
      expect do
        symbol_entity.represent(Object.new)
        symbol_entity.represent(Object.new, root: :foo)
        string_entity.represent(Object.new, root: false)
        string_entity.represent(Object.new, root: nil)
        Class.new(described_class).represent(Object.new)
      end.not_to output.to_stderr
    end
  end

  context 'when true' do
    before { described_class.symbolize_root_keys = true }

    it 'returns a Symbol key for String and Symbol declarations alike' do
      expect(string_entity.represent(Object.new).keys).to eq [:thing]
      expect(symbol_entity.represent(Object.new).keys).to eq [:thing]
      expect(string_entity.represent([Object.new]).keys).to eq [:things]
      expect(symbol_entity.represent([Object.new]).keys).to eq [:things]
    end

    it 'returns a Symbol key for String and Symbol overrides' do
      expect(symbol_entity.represent(Object.new, root: 'foo').keys).to eq [:foo]
      expect(string_entity.represent([Object.new, Object.new], root: :foo).keys).to eq [:foo]
    end

    it 'keeps the entity under the key' do
      expect(string_entity.represent(Object.new)[:thing]).to be_kind_of string_entity
      expect(string_entity.represent([Object.new])[:things].grep_v(string_entity)).to be_empty
    end

    it 'does not warn' do
      expect { string_entity.represent(Object.new) }.not_to output.to_stderr
    end

    it 'still returns the bare object when the root is nil or false' do
      expect(string_entity.represent(Object.new, root: nil)).to be_kind_of string_entity
      expect(string_entity.represent([Object.new], root: false)).to all(be_kind_of(string_entity))
    end

    it 'leaves a root override that cannot become a Symbol as given' do
      expect(string_entity.represent(Object.new, root: 1).keys).to eq [1]
    end

    it 'merges the output of String and Symbol declarations under one key' do
      merged = string_entity.represent([Object.new]).merge(symbol_entity.represent([Object.new]))
      expect(merged.keys).to eq [:things]
    end
  end

  context 'when set from a subclass' do
    let(:base) { Class.new(described_class) }

    it 'changes the same process-wide setting' do
      base.symbolize_root_keys = true

      expect(described_class.symbolize_root_keys).to be true
      expect(string_entity.represent(Object.new).keys).to eq [:thing]
    end

    it 'reads the same value from every subclass' do
      described_class.symbolize_root_keys = false

      expect(base.symbolize_root_keys).to be false
      expect(string_entity.symbolize_root_keys).to be false
    end
  end

  context 'when the warning is printed' do
    before { described_class.symbolize_root_keys = nil }

    it 'names the entity and the root key' do
      entity = Class.new(described_class) { root 'users', 'user' }
      stub_const('UserEntity', entity)

      expect { UserEntity.represent(Object.new) }.to output(/`UserEntity` returns the String root key "user"/).to_stderr
    end
  end

  context 'when false' do
    before { described_class.symbolize_root_keys = false }

    it 'returns the root key as declared, without a warning' do
      expect { string_entity.represent(Object.new) }.not_to output.to_stderr
      expect(string_entity.represent(Object.new).keys).to eq ['thing']
      expect(symbol_entity.represent(Object.new).keys).to eq [:thing]
    end
  end

  def silence_stderr
    original = $stderr
    $stderr = StringIO.new
    yield
  ensure
    $stderr = original
  end
end
