# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class IndividualSnapshotDirectory
      attr_reader :directory_path, :individual_snapshot_id,
                  :icon_file_group_table, :icon_file_table, :icon_file_group_item_table

      def initialize(directory_path:, individual_snapshot_id:,
                     icon_file_group_table:, icon_file_table:, icon_file_group_item_table:)
        raise ArgumentError, "directory_path must not be empty" if directory_path.to_s.empty?
        raise ArgumentError, "individual_snapshot_id must be >= 1" unless individual_snapshot_id.is_a?(Integer) && individual_snapshot_id >= 1

        @directory_path = directory_path
        @individual_snapshot_id = individual_snapshot_id
        @icon_file_group_table = icon_file_group_table
        @icon_file_table = icon_file_table
        @icon_file_group_item_table = icon_file_group_item_table

        populate_groups_with_files
      end

      def to_h
        {
          directory_path: @directory_path,
          individual_snapshot_id: @individual_snapshot_id,
          icon_file_group_table: @icon_file_group_table.to_h,
          icon_file_table: @icon_file_table.to_h,
          icon_file_group_item_table: @icon_file_group_item_table.to_h
        }
      end

      def self.from_h(hash)
        h = hash.transform_keys(&:to_sym)
        ift = IconFileTable.from_h(h[:icon_file_table] || {})
        ifgt = IconFileGroupTable.from_h(h[:icon_file_group_table] || {})
        ifgit = IconFileGroupItemTable.from_h(h[:icon_file_group_item_table] || {})

        dir = new(
          directory_path: h[:directory_path],
          individual_snapshot_id: h[:individual_snapshot_id],
          icon_file_group_table: ifgt,
          icon_file_table: ift,
          icon_file_group_item_table: ifgit
        )
        dir
      end

      private

      def populate_groups_with_files
        @icon_file_group_table.instance_variable_get(:@entries).each do |group|
          @icon_file_group_item_table.icon_file_ids_for(group.icon_file_group_id).each do |file_id|
            icon_file = @icon_file_table.find_by_id(file_id)
            group.instance_variable_get(:@icon_files) << icon_file if icon_file
          end
        end
      end
    end
  end
end
