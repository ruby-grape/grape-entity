# frozen_string_literal: true

require 'spec_helper'

describe Grape::Entity, '.symbolize_root_keys' do
  let(:entity) { Class.new(described_class) { root 'things', 'thing' } }
  let(:symbols) { Class.new(described_class) { root :things, :thing } }

  around do |example|
    original = described_class.symbolize_root_keys
    example.run
  ensure
    described_class.symbolize_root_keys = original
  end

  it 'preserves String roots by default and warns once for each key' do
    stub_const('ThingEntity', entity)
    expect { entity.represent({}) }.to output(/ThingEntity.*"thing".*symbolize_root_keys = true/).to_stderr
    expect { entity.represent([]) }.to output(/"things"/).to_stderr
    expect do
      expect(entity.represent({}).keys).to eq ['thing']
      expect(entity.represent([])).to eq('things' => [])
    end.not_to output.to_stderr
  end

  it 'does not warn for Symbol or disabled roots' do
    expect do
      symbols.represent({})
      entity.represent({}, root: :other)
      entity.represent({}, root: nil)
      entity.represent([], root: false)
    end.not_to output.to_stderr
  end

  it 'remembers the original root if the caller changes the String' do
    key = +'old'
    expect { entity.represent({}, root: key) }.to output(/"old"/).to_stderr
    key.replace('new')
    expect { entity.represent({}, root: 'old') }.not_to output.to_stderr
    expect { entity.represent({}, root: key) }.to output(/"new"/).to_stderr
  end

  it 'forgets old warnings when overrides keep changing' do
    expect do
      33.times { |i| entity.represent({}, root: i.to_s) }
    end.to output(/"32"/).to_stderr
    expect { entity.represent({}, root: '32') }.not_to output.to_stderr
    expect { entity.represent({}, root: '0') }.to output(/"0"/).to_stderr
  end

  it 'escapes a root override in the warning without changing its encoding' do
    key = "a\nb".encode('UTF-16LE')
    expect do
      expect(entity.represent({}, root: key).keys).to eq [key]
    end.to output(/"a\\nb"/).to_stderr
  end

  it 'routes the same key on different entities through the configured deprecator' do
    original = described_class.deprecator.behavior
    described_class.deprecator.behavior = proc { |message| raise message }
    expect { entity.represent({}) }.to raise_error(RuntimeError, /"thing"/)
    expect { symbols.represent({}, root: 'thing') }.to raise_error(RuntimeError, /"thing"/)
  ensure
    described_class.deprecator.behavior = original
  end

  it 'keeps raising on repeated calls when the deprecator raises' do
    original = described_class.deprecator.behavior
    described_class.deprecator.behavior = proc { |message| raise message }
    2.times { expect { entity.represent({}) }.to raise_error(RuntimeError, /"thing"/) }
  ensure
    described_class.deprecator.behavior = original
  end

  it 'still warns after the deprecator is silenced temporarily' do
    expect { described_class.deprecator.silence { entity.represent({}) } }.not_to output.to_stderr
    expect { entity.represent({}) }.to output(/"thing"/).to_stderr
  end

  it 'preserves declared keys without warning when false' do
    described_class.symbolize_root_keys = false
    expect do
      expect(entity.represent([])).to eq('things' => [])
      expect(symbols.represent([])).to eq(things: [])
    end.not_to output.to_stderr
  end

  it 'symbolizes declarations and overrides across entities when enabled on a subclass' do
    entity.symbolize_root_keys = true
    expect(described_class.symbolize_root_keys).to be true
    expect do
      expect(entity.represent({})).to match(thing: an_instance_of(entity))
      expect(entity.represent([]).merge(symbols.represent([]))).to eq(things: [])
      expect(symbols.represent({}, root: 'other')).to match(other: an_instance_of(symbols))
    end.not_to output.to_stderr
  end

  it 'leaves disabled and non-symbolizable roots alone when true' do
    described_class.symbolize_root_keys = true
    expect(entity.represent({}, root: nil)).to be_an_instance_of(entity)
    expect(entity.represent([], root: false)).to eq []
    expect(entity.represent([], root: 1)).to eq(1 => [])
  end
end
