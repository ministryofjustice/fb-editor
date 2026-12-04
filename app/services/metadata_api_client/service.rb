module MetadataApiClient
  class Service < Resource
    def self.all_services(page:, per_page:, query: '')
      response = connection.get(
        '/services',
        {
          page:,
          per_page:,
          query:
        }
      ).body

      {
        total_services: response['total_services'],
        services: Array(response['services']).map { |service| new(service) }
      }
    end

    def self.published_services(batch:)
      payload = { services: batch.to_h }
      Rails.logger.info "\nREQUEST:\n"
      Rails.logger.info "BATCH:\n#{batch.to_h}"
      Rails.logger.info "BATCH SERVICE IDS:\n#{batch.to_h.keys}"
      Rails.logger.info "BATCH SERVICE COUNT:\n#{batch.to_h.keys.size}"
      Rails.logger.info "PAYLOAD:\n#{payload}\n"
      response = connection.post('/services/published_metadata') { |req|
        req.body = payload.to_json
      }.body

      Rails.logger.info "\nRESPONSE:\n"
      Rails.logger.info "TOTAL SERVICES:\n#{response['total_services']}"
      Rails.logger.info "SERVICE COUNT:\n#{response['services'].count}"
      Rails.logger.info "SERVICE_IDS:\n#{response['services'].pluck('service_id')}"

      {
        total_services: response['total_services'],
        services: Array(response['services']).map { |service| new(service) }
      }
    end

    def self.all(user_id:)
      response = connection.get("/services/users/#{user_id}").body['services']
      Array(response).map { |service| new(service) }
    end

    def self.latest_version(service_id)
      new(
        connection.get("/services/#{service_id}/versions/latest").body
      ).metadata
    end

    def self.create(payload)
      response = connection.post('/services', payload)
      new(response.body)
    rescue Faraday::UnprocessableEntityError => e
      error_messages(e)
    end

    def self.delete(service_id)
      connection.delete(ActionController::Base.helpers.sanitize("/services/#{service_id}"))
    rescue Faraday::BadRequestError => e
      error_messages(e)
    end

    def self.published_services_by_deployment_environment(deployment_environments:)
      published_services = PublishService.where.not(version_id: nil)
      published_services = published_services.where(deployment_environment: deployment_environments) if deployment_environments.present?
      published_services.group_by(&:service_id)
        .map { |k, v| { k.to_s => { versions: v.pluck(:version_id).uniq } } }
        .reduce({}, :merge)
    end
  end
end
