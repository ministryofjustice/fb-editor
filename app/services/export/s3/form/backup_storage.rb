# frozen_string_literal: true

module Export
  module S3::Form
    # Thin wrapper around the S3 operations the backup needs.
    class BackupStorage
      DEFAULT_CONTENT_TYPE = 'application/zip'

      attr_reader :bucket, :s3_client

      def initialize(bucket:, s3_client:)
        @bucket = bucket
        @s3_client = s3_client
      end

      def ensure_bucket!
        @s3_client.create_bucket(create_bucket_params)
      rescue Aws::S3::Errors::BucketAlreadyOwnedByYou, Aws::S3::Errors::BucketAlreadyExists
        nil # Already exists; nothing to do.
      end

      def upload(file_path:, key:)
        File.open(file_path, 'rb') do |file|
          @s3_client.put_object(
            bucket: bucket,
            key: key,
            body: file,
            content_type: DEFAULT_CONTENT_TYPE
          )
        end
      end

      private

      # AWS S3 requires an explicit location constraint for regions other than us-east-1.
      def create_bucket_params
        params = { bucket: bucket }
        params[:create_bucket_configuration] = { location_constraint: region } if region.present? && region != 'us-east-1'
        params
      end

      def region
        @s3_client.config&.region
      end
    end
  end
end
