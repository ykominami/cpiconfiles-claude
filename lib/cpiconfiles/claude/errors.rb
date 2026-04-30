# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class Error < StandardError; end

    class ScanError < Error; end
    class ScanTargetNotFoundError < ScanError; end
    class ScanTargetNotDirectoryError < ScanError; end
    class ImageMetaReadError < ScanError; end

    class GroupError < Error; end
    class DuplicateSizeError < GroupError; end
    class UnknownGroupError < GroupError; end

    class SnapshotError < Error; end
    class UnknownScanTargetError < SnapshotError; end

    class CopyError < Error; end
    class Sha256VerificationError < CopyError; end
    class EmptyGroupError < CopyError; end
    class FileSystemError < CopyError; end

    class SamplingError < Error; end
    class NoCandidateError < SamplingError; end

    class StorageError < Error; end
    class StorageSaveError < StorageError; end
    class StorageFileNotFoundError < StorageError; end
    class StorageCorruptedError < StorageError; end
  end
end
