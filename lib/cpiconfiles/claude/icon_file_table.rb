# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class IconFileTable
      def initialize
        @entries = []
      end

      def add(file_path:, sha256:, width:, height:)
        raise ArgumentError, "duplicate identity" if find_by_identity(file_path: file_path, sha256: sha256)

        id = @entries.size
        icon_file = IconFile.new(icon_file_id: id, file_path: file_path, sha256: sha256, width: width, height: height)
        @entries << icon_file
        icon_file
      end

      def find_by_id(icon_file_id)
        @entries[icon_file_id]
      end

      def find_by_identity(file_path:, sha256:)
        @entries.find { |e| e.file_path == file_path && e.sha256 == sha256 }
      end

      def size
        @entries.size
      end

      def to_a
        @entries.dup
      end

      def to_h
        { entries: @entries.map(&:to_h) }
      end

      def self.from_h(hash)
        table = new
        h = hash.transform_keys(&:to_sym)
        (h[:entries] || []).each do |entry_h|
          e = entry_h.transform_keys(&:to_sym)
          table.instance_variable_get(:@entries) << IconFile.from_h(e)
        end
        table
      end
    end
  end
end
