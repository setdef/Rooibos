# frozen_string_literal: true

#--
# SPDX-FileCopyrightText: 2026 Kerrick Long <me@kerricklong.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
#++

require "bundler/gem_tasks"
require "ratatui_ruby/devtools"

RatatuiRuby::Devtools.install_gem_tasks!(
  # The welcome screen goes into every app rooibos new generates.
  snippet_paths: %w[examples/ sig/examples/ lib/rooibos/welcome.rb]
)

# Import project-specific tasks
Dir.glob("tasks/*.rake").each { |r| import r }

task default: %w[lint:fix install:force test lint reuse steep]
