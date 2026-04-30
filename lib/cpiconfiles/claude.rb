# frozen_string_literal: true

require_relative "claude/version"
require_relative "claude/errors"
require_relative "claude/icon_file"
require_relative "claude/icon_file_table"
require_relative "claude/icon_file_group"
require_relative "claude/icon_file_group_table"
require_relative "claude/icon_file_group_item_table"
require_relative "claude/scan_target_directory"
require_relative "claude/scan_target_directory_table"
require_relative "claude/individual_snapshot"
require_relative "claude/individual_snapshot_directory"
require_relative "claude/snapshot_table"
require_relative "claude/snapshot_directory"
require_relative "claude/global_icon_file_group_table"
require_relative "claude/copy_mapping"
require_relative "claude/copy_mapping_table"
require_relative "claude/image_meta"
require_relative "claude/scanner"
require_relative "claude/storage"
require_relative "claude/cli"

module Cpiconfiles
  module Claude
    # Error base class is defined in errors.rb
  end
end
