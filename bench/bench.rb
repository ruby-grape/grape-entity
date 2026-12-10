# frozen_string_literal: true
#
# Serialization benchmark for Grape::Entity.
#
# Run from the repo root:
#   ruby bench/bench.rb
#
# It builds a handful of realistic entity/object graphs, warms up, then
# measures `represent(..., serializable: true)` over several iterations and
# reports the *minimum* wall time per operation (least noisy).
#
# The numbers are illustrative, not absolute: they depend on the machine and
# Ruby version. The point is the before/after ratio for a given machine.

$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))

require 'benchmark'
require 'grape-entity'

# ---------------------------------------------------------------------------
# Models
# ---------------------------------------------------------------------------
module Models
  class Person
    attr_accessor :id, :name, :email, :active, :tags

    def initialize(id:, name:, email: "e#{id}@x", active: true, tags: %w[a b])
      @id, @name, @email, @active, @tags = id, name, email, active, tags
    end
  end

  class Comment
    attr_accessor :id, :body, :author

    def initialize(id:, body:, author:)
      @id, @body, @author = id, body, author
    end
  end

  class Post
    attr_accessor :id, :title, :author, :comments

    def initialize(id:, title:, author:, comments: [])
      @id, @title, @author, @comments = id, title, author, comments
    end
  end

  class Blog
    attr_reader :id, :name, :posts

    def initialize(id:, name:, posts: [])
      @id, @name, @posts = id, name, posts
    end
  end
end

# ---------------------------------------------------------------------------
# Entities
# ---------------------------------------------------------------------------
module Entities
  class Person < Grape::Entity
    expose :id, :name, :email, :active
    expose :tag_count, proc: ->(m, _o) { m.tags.size }
    expose :full_name, proc: ->(m, _o) { "#{m.name}" }
  end

  class Comment < Grape::Entity
    expose :id, :body
    expose :author, using: 'Entities::Person'
  end

  class Post < Grape::Entity
    expose :id, :title
    expose :author, using: 'Entities::Person'
    expose :comments, using: 'Entities::Comment'
  end

  class Blog < Grape::Entity
    expose :id, :name
    expose :posts, using: 'Entities::Post'
  end
end

# ---------------------------------------------------------------------------
# Data builders
# ---------------------------------------------------------------------------
def build_people(count)
  count.times.map { |i| Models::Person.new(id: i, name: "Person #{i}") }
end

def build_blog(posts:, comments: 3)
  people = build_people(posts * comments)
  blog = Models::Blog.new(id: 1, name: 'My Blog')
  posts.times do |p|
    post = Models::Post.new(id: p, title: "Post #{p}", author: people[p * comments])
    comments.times do |c|
      post.comments << Models::Comment.new(id: p * 10 + c, body: "c#{c}", author: people[p * comments + c])
    end
    blog.posts << post
  end
  blog
end

# ---------------------------------------------------------------------------
# Runner
# ---------------------------------------------------------------------------
def bench(name, iters, runs: 5, &block)
  block.call # warmup
  best = Float::INFINITY
  runs.times do
    elapsed = Benchmark.realtime { iters.times { block.call } }
    best = elapsed if elapsed < best
  end
  format('  %-32s %10.2f us/op', name, best / iters * 1_000_000)
end

blog = build_blog(posts: 2, comments: 3)
people = build_people(100)
one = build_people(1).first
big_blog = build_blog(posts: 10, comments: 5)

puts 'grape-entity serialization benchmark (min of 5 runs, serializable: true)'
puts
puts bench('nested single blog', 2000) { Entities::Blog.represent(blog, serializable: true) }
puts bench('collection of 100 people', 1500) { Entities::Person.represent(people, serializable: true) }
puts bench('single person (6 fields)', 10_000) { Entities::Person.represent(one, serializable: true) }
puts bench('collection 100 + only', 1000) { Entities::Person.represent(people, only: %i[id name], serializable: true) }
puts bench('collection 100 + except', 1000) { Entities::Person.represent(people, except: %i[email tags], serializable: true) }
puts bench('deep blog (10 posts x 5 comments)', 300) { Entities::Blog.represent(big_blog, serializable: true) }
