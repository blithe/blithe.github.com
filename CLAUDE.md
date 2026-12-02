# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Personal website for blitherocher.com — a Jekyll static site hosted on GitHub Pages.

## Commands

- **Serve locally:** `bundle exec jekyll serve` (site available at http://localhost:4000)
- **Build:** `bundle exec jekyll build` (outputs to `_site/`)
- **Install dependencies:** `bundle install`
- **Run tests:** `bundle exec rake test` (builds the site into a temp dir and checks the output; also the default rake task)
- **Create a new blog post:** `rake post title="My Post Title"` (optionally `date="YYYY-MM-DD"`)

## Architecture

- **Jekyll 4.4** on Ruby 4.0 (the Gemfile allows any 4.0.x; `.ruby-version` selects 4.0.6 for local version managers, CI uses the latest 4.0.x); only plugin is `jekyll-feed`
- Two layouts in `_layouts/`: `default.html` (full page shell with header/nav/footer) and `post.html` (identical structure, used for blog posts). Both layouts contain the complete HTML document including `<head>`, Google Analytics, header with navigation, and footer — they do not nest into each other despite their front matter suggesting otherwise.
- Pages: `index.html` (about/bio), `blog.html` (post listing via Liquid loop), `resume.html`
- Blog posts live in `_posts/` as HTML files (not Markdown) with `layout: post` front matter
- Static assets served from `stylesheets/`, `javascripts/`, and `images/`; some images hosted externally on S3
- `static.json` configures clean URLs and HTTPS with `_site/` as root
- `CNAME` points to blitherocher.com
- `_config.yml` excludes `test/` from the built site
- Tests live in `test/` (Minitest). `test/site_build_test.rb` builds the whole site and checks every post is published, the blog index links every post, internal links and assets resolve, no Liquid is left unrendered, and `feed.xml` is valid Atom

## Deployment

Pushes to `master` deploy automatically via GitHub Pages. The `Test` GitHub Actions workflow runs `rake test` on every push and pull request.
