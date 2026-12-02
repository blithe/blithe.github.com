# frozen_string_literal: true

# Builds the Jekyll site once into a temporary directory and checks that the
# output is complete and well-formed. Run with `bundle exec rake test`.

require "minitest/autorun"
require "jekyll"
require "rexml/document"
require "tmpdir"
require "fileutils"

class SiteBuildTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  DEST = Dir.mktmpdir("blithe-site-")

  Minitest.after_run { FileUtils.remove_entry(DEST) }

  # Build once for the whole test run; every test reads from the same output.
  SITE = begin
    config = Jekyll.configuration(
      "source" => ROOT,
      "destination" => DEST,
      "quiet" => true,
    )
    site = Jekyll::Site.new(config)
    site.process
    site
  end

  def posts
    SITE.posts.docs
  end

  def built(path)
    File.join(DEST, path)
  end

  def read(path)
    File.read(built(path), encoding: "UTF-8")
  end

  def html_files
    Dir.glob(File.join(DEST, "**", "*.html"))
  end

  def test_every_source_post_is_published
    source_posts = Dir.glob(File.join(ROOT, "_posts", "*.html"))
    assert_equal source_posts.size, posts.size, "some posts in _posts were not built"
    refute_empty posts

    posts.each do |post|
      assert File.file?(built(post.url)), "missing output for #{post.relative_path} at #{post.url}"
    end
  end

  def test_top_level_pages_are_built
    %w[index.html blog.html resume.html feed.xml stylesheets/styles.css].each do |path|
      assert File.file?(built(path)), "missing #{path}"
    end
  end

  def test_blog_index_links_every_post
    blog = read("blog.html")

    posts.each do |post|
      assert_includes blog, %(href="#{post.url}"), "blog.html does not link to #{post.url}"
      assert_includes blog, post.data["title"], "blog.html does not mention #{post.data["title"].inspect}"
    end
  end

  def test_posts_render_inside_the_post_layout
    posts.each do |post|
      html = read(post.url)
      assert_includes html, "<!DOCTYPE html>", "#{post.url} is not a full HTML document"
      assert_includes html, "<title>#{post.data["title"]} — Blithe Rocher</title>", "#{post.url} has the wrong <title>"
      assert_includes html, "<nav>", "#{post.url} is missing the site navigation"
      assert_includes html, %(href="/stylesheets/styles.css"), "#{post.url} does not load the stylesheet"
    end
  end

  def test_no_unrendered_liquid_in_output
    html_files.each do |file|
      content = File.read(file, encoding: "UTF-8")
      refute_match(/\{\{|\{%/, content, "#{file.delete_prefix(DEST)} contains unrendered Liquid")
    end
  end

  def test_internal_links_and_assets_resolve
    broken = []

    html_files.each do |file|
      File.read(file, encoding: "UTF-8").scan(/(?:href|src)="(\/[^"\/][^"#?]*)/) do |(path)|
        target = built(path)
        next if File.file?(target)
        next if File.file?(File.join(target, "index.html"))

        broken << "#{file.delete_prefix(DEST)} -> #{path}"
      end
    end

    assert_empty broken, "broken internal references:\n  #{broken.uniq.join("\n  ")}"
  end

  def test_feed_is_valid_atom_with_recent_posts
    doc = REXML::Document.new(read("feed.xml"))
    assert_equal "feed", doc.root.name

    entries = doc.root.get_elements("entry")
    expected = [posts.size, 10].min # jekyll-feed publishes the 10 newest posts by default
    assert_equal expected, entries.size, "feed.xml should contain #{expected} entries"

    newest = posts.max_by(&:date)
    assert_equal newest.data["title"], entries.first.get_text("title").value
  end
end
