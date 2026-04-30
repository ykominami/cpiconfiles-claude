# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class IconFile
      attr_reader :icon_file_id, :file_path, :sha256, :width, :height

      def initialize(icon_file_id:, file_path:, sha256:, width:, height:)
        raise ArgumentError, "icon_file_id must be >= 0" unless icon_file_id.is_a?(Integer) && icon_file_id >= 0
        raise ArgumentError, "file_path must not be empty" if file_path.to_s.empty?
        raise ArgumentError, "sha256 must be 64 hex chars" unless sha256.to_s.match?(/\A[0-9a-f]{64}\z/i)
        raise ArgumentError, "width must be >= 1" unless width.is_a?(Integer) && width >= 1
        raise ArgumentError, "height must be >= 1" unless height.is_a?(Integer) && height >= 1

        @icon_file_id = icon_file_id
        @file_path = file_path
        @sha256 = sha256
        @width = width
        @height = height
      end

      def ==(other)
        other.is_a?(IconFile) && file_path == other.file_path && sha256 == other.sha256
      end

      def size_label
        "#{@width}x#{@height}"
      end

      def to_h
        { icon_file_id: @icon_file_id, file_path: @file_path, sha256: @sha256, width: @width, height: @height }
      end

      def self.from_h(hash)
        h = hash.transform_keys(&:to_sym)
        new(
          icon_file_id: h[:icon_file_id],
          file_path: h[:file_path],
          sha256: h[:sha256],
          width: h[:width],
          height: h[:height]
        )
      end
    end
  end
end
