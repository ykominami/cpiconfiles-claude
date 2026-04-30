# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class ScanTargetDirectory
      attr_reader :scan_target_directory_id, :directory_path

      def initialize(scan_target_directory_id:, directory_path:)
        raise ArgumentError, "directory_path must not be empty" if directory_path.to_s.empty?

        @scan_target_directory_id = scan_target_directory_id
        @directory_path = directory_path
      end

      def ==(other)
        other.is_a?(ScanTargetDirectory) && directory_path == other.directory_path
      end

      def to_h
        { scan_target_directory_id: @scan_target_directory_id, directory_path: @directory_path }
      end

      def self.from_h(hash)
        h = hash.transform_keys(&:to_sym)
        new(scan_target_directory_id: h[:scan_target_directory_id], directory_path: h[:directory_path])
      end
    end
  end
end
