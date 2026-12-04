# frozen_string_literal: true

require 'json'
require 'zip'

module Export
  module S3::Form
    # Streams version entries straight into a ZIP archive (no intermediate
    # JSON files on disk). Layout: <service_id>/<version_id>.json
    class ZipArchiveWriter
      class EmptyArchiveError < StandardError
        def initialize(msg = 'No version metadata files were generated')
          super
        end
      end

      UNSAFE_CHARACTERS = /[^0-9A-Za-z._-]/
      TIMESTAMP_FORMAT  = '%Y%m%dT%H%M%S'

      def write(zip_path, services)
        count = 0

        Zip::OutputStream.open(zip_path) do |zip|
          services.each do |service|
            write_service_entry(zip, service)
            count += 1
          end
        end

        if count.zero?
          File.delete(zip_path) if File.exist?(zip_path)
          raise EmptyArchiveError
        end

        zip_path
      end

      private

      def write_service_entry(zip, service)
        write_service_file(zip, service)
        write_settings_file(zip, service) if service.settings.present?
        write_items_file(zip, service) if service.items.present?
        write_versions_files(zip, service) if service.versions.present?
      end

      def write_service_file(zip, service)
        zip.put_next_entry(file_path(service, 'service.json'))
        zip.write(JSON.pretty_generate({
          id: service.service_id,
          name: service.service_name,
          created_by: service.service_created_by,
          created_at: service.service_created_at,
          updated_at: service.service_updated_at
        }))
      end

      def write_settings_file(zip, service)
        zip.put_next_entry(file_path(service, 'settings.json'))
        zip.write(JSON.pretty_generate(service.settings.as_json(except: :id)))
      end

      def write_items_file(zip, service)
        zip.put_next_entry(file_path(service, 'items.json'))
        zip.write(JSON.pretty_generate(service.items.as_json(except: :id)))
      end

      def write_versions_files(zip, service)
        service.versions.each do |version|
          zip.put_next_entry(file_path(service, version_filename(version)))
          zip.write(JSON.pretty_generate(version.metadata))
        end
      end

      def file_path(service, file_name)
        File.join(safe_name(service.service_id), file_name)
      end

      def version_filename(version)
        timestamp = format_timestamp(version.created_at)
        locale = safe_name(version.locale)
        env = safe_name(version.deployment_environments)
        version_id = safe_name(version.version_id)

        "version_#{timestamp}_#{locale}_#{env}_#{version_id}.json"
      end

      def format_timestamp(timestamp_str)
        return Time.current.strftime(TIMESTAMP_FORMAT) if timestamp_str.blank?

        parsed = Time.zone.parse(timestamp_str.to_s)
        parsed ? parsed.strftime(TIMESTAMP_FORMAT) : Time.current.strftime(TIMESTAMP_FORMAT)
      rescue StandardError
        Time.current.strftime(TIMESTAMP_FORMAT)
      end

      # Prevents IDs from introducing unexpected directory paths.
      def safe_name(value)
        value.to_s.gsub(UNSAFE_CHARACTERS, '_')
      end
    end
  end
end
