# frozen_string_literal: true

require 'tmpdir'

module Export
  module S3::Form
    # Orchestrates a full metadata backup: reads every service version from the
    # Metadata API, packs it into a ZIP archive and uploads it to S3.
    #
    # Export::S3::Form::MetadataBackup.call(bucket: ENV.fetch("AWS_S3_METADATA_BACKUP_BUCKET"), batch_size: 20)
    # => "metadata-backups/metadata-backup-20261102T120000Z.zip"
    class MetadataBackup
      class Error < StandardError; end

      DEFAULT_BATCH_SIZE = 20
      DEFAULT_S3_PREFIX = 'metadata-backups'
      REGION            = 'eu-west-2'
      ZIP_FILENAME      = 'metadata_backup.zip'

      attr_reader :bucket, :source, :archive_writer, :storage, :prefix

      def self.call(**options)
        new(**options).call
      end

      def initialize(
        bucket: ENV.fetch('AWS_S3_METADATA_BACKUP_BUCKET', nil),
        batch_size: DEFAULT_BATCH_SIZE,
        ensure_bucket: false,
        deployment_environments: [],
        s3_client: nil,
        source: nil,
        archive_writer: nil,
        storage: nil,
        prefix: DEFAULT_S3_PREFIX,
        logger: Rails.logger
      )
        raise ArgumentError, 'Bucket name is required' if bucket.blank?

        @bucket = bucket
        @ensure_bucket = ensure_bucket
        @prefix = prefix
        @logger = logger

        @source = source || MetadataSource.new(
          batch_size: batch_size,
          deployment_environments: deployment_environments
        )
        @archive_writer = archive_writer || ZipArchiveWriter.new
        @storage = storage || BackupStorage.new(
          bucket: bucket,
          s3_client: s3_client || Aws::S3::Client.new(region: REGION)
        )
      end

      # Runs the backup and returns the S3 object key.
      def call
        @storage.ensure_bucket! if @ensure_bucket

        key = build_key
        log(:info, "Starting metadata backup to s3://#{bucket}/#{key}")

        Dir.mktmpdir('metadata_backup') do |dir|
          zip_path = File.join(dir, ZIP_FILENAME)

          generate_archive(zip_path)
          @storage.upload(file_path: zip_path, key: key)
        end

        log(:info, "Metadata backup uploaded to s3://#{@storage.bucket}/#{key}")
        key
      end

      private

      def generate_archive(zip_path)
        @archive_writer.write(zip_path, @source.each_service_version)

        size = File.size?(zip_path)
        raise Error, 'Archive is empty, refusing to upload' unless size && size.positive?
      rescue ZipArchiveWriter::EmptyArchiveError => e
        raise Error, e.message
      end

      def build_key
        timestamp = Time.current.utc.strftime('%Y%m%dT%H%M%SZ')
        filename  = "metadata-backup-#{timestamp}.zip"

        [prefix, filename].reject(&:empty?).join('/')
      end

      def log(level, message)
        @logger&.public_send(level, "[MetadataBackup] #{message}")
      end
    end
  end
end
