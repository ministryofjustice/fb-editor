# frozen_string_literal: true

module Export
  module S3::Form
    # Reads services with their metadata, items and settings from the Metadata API
    # and exposes them as a stream of ServiceEntry objects.
    #
    # Services are fetched page by page and yielded lazily, so memory use stays
    # flat regardless of how many services exist.
    #
    #   source = Export::S3::Form::MetadataSource.new(batch_size: 20)
    #   source.each_service_version { |entry| ... } # entry is a ServiceEntry
    #   source.each_service_version.first(5)        # also works without a block
    class MetadataSource
      class Error < StandardError; end

      DEFAULT_BATCH_SIZE = 20

      VersionEntry = Struct.new(:version_id, :service_id, :metadata, :created_at, :locale, :deployment_environments, keyword_init: true)
      ServiceEntry = Struct.new(:service_id, :service_name, :settings, :items, :versions, :service_created_by, :service_created_at, :service_updated_at, keyword_init: true)

      attr_reader :batch_size, :deployment_environments, :service_api, :settings_model

      def initialize(
        batch_size: DEFAULT_BATCH_SIZE,
        deployment_environments: [],
        service_api: MetadataApiClient::Service,
        settings_model: ServiceConfiguration
      )
        @batch_size = batch_size
        @service_api = service_api
        @settings_model = settings_model
        @deployment_environments = Array(deployment_environments)
      end

      # Yields one ServiceEntry per service, each holding all of its versions.
      # Returns an Enumerator when called without a block.
      def each_service_version
        return enum_for(:each_service_version) unless block_given?

        each_page_of_services do |services|
          settings_by_service = load_settings(services.map(&:id))

          services.each do |service|
            yield build_service_entry(service, settings_by_service.fetch(service.id, []))
          end
        end
      end

      private

      def published_services
        @published_services ||= @service_api.published_services_by_deployment_environment(
          deployment_environments: @deployment_environments
        ) || {}
      end

      def each_page_of_services
        published_services.each_slice(@batch_size).each do |batch|
          services = fetch_batch(batch: batch)
          next if services.empty?

          yield services
        end
      end

      # One query per page of services instead of one per service.
      def load_settings(service_ids)
        return {} if service_ids.empty?

        @settings_model.where(service_id: service_ids).to_a.group_by(&:service_id)
      end

      def build_service_entry(service, settings)
        payload = service.metadata || {}

        ServiceEntry.new(
          service_id: service.id,
          service_name: service.name,
          service_created_by: payload['service_created_by'] || payload[:service_created_by],
          service_created_at: payload['service_created_at'] || payload[:service_created_at],
          service_updated_at: payload['service_updated_at'] || payload[:service_updated_at],
          settings: settings,
          items: payload['items'] || payload[:items] || [],
          versions: Array(payload['metadata'] || payload[:metadata]).map { |version| build_version_entry(version) }
        )
      end

      def build_version_entry(version)
        VersionEntry.new(
          version_id: version['id'] || version[:id],
          service_id: version['service_id'] || version[:service_id],
          metadata: version['data'] || version[:data],
          created_at: version['created_at'] || version[:created_at],
          locale: version['locale'] || version[:locale],
          deployment_environments: @deployment_environments.join('_')
        )
      end

      def fetch_batch(batch:)
        response = @service_api.published_services(batch: batch)
        Array(response && response[:services])
      end
    end
  end
end
