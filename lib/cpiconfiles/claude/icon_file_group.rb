# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class IconFileGroup
      attr_reader :icon_file_group_id, :directory_path, :prefix

      def initialize(icon_file_group_id:, directory_path:, prefix:)
        raise ArgumentError, "icon_file_group_id must be >= 0" unless icon_file_group_id.is_a?(Integer) && icon_file_group_id >= 0
        raise ArgumentError, "directory_path must not be empty" if directory_path.to_s.empty?
        raise ArgumentError, "prefix must not be empty" if prefix.to_s.empty?

        @icon_file_group_id = icon_file_group_id
        @directory_path = directory_path
        @prefix = prefix
        @icon_files = []
      end

      def add_icon_file(icon_file)
        duplicate = @icon_files.any? { |f| f.width == icon_file.width && f.height == icon_file.height }
        raise DuplicateSizeError, "size #{icon_file.size_label} already exists in group #{@icon_file_group_id}" if duplicate

        @icon_files << icon_file
        self
      end

      def icon_files
        @icon_files.sort_by(&:icon_file_id)
      end

      def size
        @icon_files.size
      end

      def include_sizes?(size_list)
        labels = size_labels
        size_list.all? { |s| labels.include?(s) }
      end

      def size_labels
        @icon_files.map(&:size_label)
      end

      def to_h
        { icon_file_group_id: @icon_file_group_id, directory_path: @directory_path, prefix: @prefix }
      end

      def self.from_h(hash)
        h = hash.transform_keys(&:to_sym)
        new(icon_file_group_id: h[:icon_file_group_id], directory_path: h[:directory_path], prefix: h[:prefix])
      end
    end
  end
end
