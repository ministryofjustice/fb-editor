require 'rails_helper'

RSpec.describe Export::S3::Form::MetadataSource do
  subject(:metadata_source) { described_class.new(batch_size: batch_size) }

  let(:batch_size) { 2 }
  let(:service_1) do
    double(
      id: 'service-1',
      name: 'Service One',
      metadata: {
        'items' => [{ 'id' => 'item-1' }],
        'metadata' => [
          {
            'id' => 'v1',
            'service_id' => 'service-1',
            'data' => { 'title' => 'Form 1' },
            'created_at' => '2026-01-01T00:00:00Z',
            'locale' => 'en'
          }
        ]
      }
    )
  end
  let(:service_2) do
    double(
      id: 'service-2',
      name: 'Service Two',
      metadata: {
        'items' => [],
        'metadata' => []
      }
    )
  end
  let(:setting_1) { double(service_id: 'service-1', name: 'SETTING_A') }
  let(:published_services_data) do
    {
      'service-1' => { versions: %w[v1] },
      'service-2' => { versions: [] }
    }
  end

  before do
    allow(ServiceConfiguration).to receive(:where).with(service_id: %w[service-1 service-2]).and_return([setting_1])
  end

  describe '#each_service_version' do
    context 'without a block' do
      it 'returns an Enumerator' do
        expect(metadata_source.each_service_version).to be_an(Enumerator)
      end
    end

    context 'with a block' do
      before do
        allow(MetadataApiClient::Service).to receive(:published_services_by_deployment_environment)
          .with(deployment_environments: [])
          .and_return(published_services_data)
        allow(MetadataApiClient::Service).to receive(:published_services)
          .with(batch: published_services_data.to_a)
          .and_return({ services: [service_1, service_2] })
      end

      it 'yields ServiceEntry for each service with settings and versions' do
        entries = []
        metadata_source.each_service_version { |entry| entries << entry }

        expect(entries.size).to eq(2)

        entry_1 = entries.first
        expect(entry_1.service_id).to eq('service-1')
        expect(entry_1.service_name).to eq('Service One')
        expect(entry_1.settings).to eq([setting_1])
        expect(entry_1.items).to eq([{ 'id' => 'item-1' }])
        expect(entry_1.versions.size).to eq(1)

        version = entry_1.versions.first
        expect(version.version_id).to eq('v1')
        expect(version.service_id).to eq('service-1')
        expect(version.metadata).to eq({ 'title' => 'Form 1' })
        expect(version.created_at).to eq('2026-01-01T00:00:00Z')
        expect(version.locale).to eq('en')
        expect(version.deployment_environments).to eq('')

        entry_2 = entries.second
        expect(entry_2.service_id).to eq('service-2')
        expect(entry_2.service_name).to eq('Service Two')
        expect(entry_2.settings).to eq([])
        expect(entry_2.items).to eq([])
        expect(entry_2.versions).to eq([])
      end

      it 'fetches services in batches' do
        expect(MetadataApiClient::Service).to receive(:published_services)
          .with(batch: published_services_data.to_a)
          .once
          .and_return({ services: [service_1, service_2] })

        metadata_source.each_service_version.to_a
      end
    end

    context 'with multiple batches' do
      let(:batch_size) { 1 }

      before do
        allow(MetadataApiClient::Service).to receive(:published_services_by_deployment_environment)
          .with(deployment_environments: [])
          .and_return(published_services_data)
        allow(ServiceConfiguration).to receive(:where).with(service_id: %w[service-1]).and_return([setting_1])
        allow(ServiceConfiguration).to receive(:where).with(service_id: %w[service-2]).and_return([])
      end

      it 'fetches each batch from MetadataApiClient' do
        expect(MetadataApiClient::Service).to receive(:published_services)
          .with(batch: [['service-1', { versions: %w[v1] }]])
          .once
          .and_return({ services: [service_1] })
        expect(MetadataApiClient::Service).to receive(:published_services)
          .with(batch: [['service-2', { versions: [] }]])
          .once
          .and_return({ services: [service_2] })

        entries = metadata_source.each_service_version.to_a
        expect(entries.size).to eq(2)
      end
    end

    context 'when service metadata is nil' do
      let(:service_empty_metadata) { double(id: 'service-nil', name: 'Empty', metadata: nil) }

      before do
        allow(MetadataApiClient::Service).to receive(:published_services_by_deployment_environment)
          .with(deployment_environments: [])
          .and_return({ 'service-nil' => { versions: [] } })
        allow(MetadataApiClient::Service).to receive(:published_services)
          .with(batch: [['service-nil', { versions: [] }]])
          .and_return({ services: [service_empty_metadata] })
        allow(ServiceConfiguration).to receive(:where).with(service_id: %w[service-nil]).and_return([])
      end

      it 'handles nil metadata gracefully' do
        entry = metadata_source.each_service_version.first
        expect(entry.service_id).to eq('service-nil')
        expect(entry.items).to eq([])
        expect(entry.versions).to eq([])
      end
    end

    context 'when deployment_environments are provided' do
      subject(:metadata_source) do
        described_class.new(batch_size: batch_size, deployment_environments: %w[dev production])
      end

      before do
        allow(MetadataApiClient::Service).to receive(:published_services_by_deployment_environment)
          .with(deployment_environments: %w[dev production])
          .and_return({ 'service-1' => { versions: %w[v1] } })
        allow(MetadataApiClient::Service).to receive(:published_services)
          .with(batch: [['service-1', { versions: %w[v1] }]])
          .and_return({ services: [service_1] })
        allow(ServiceConfiguration).to receive(:where).with(service_id: %w[service-1]).and_return([setting_1])
      end

      it 'passes deployment_environments to the API client and sets deployment_environments on VersionEntry' do
        entry = metadata_source.each_service_version.first
        expect(entry.versions.first.deployment_environments).to eq('dev_production')
      end
    end

    context 'when no published services exist' do
      before do
        allow(MetadataApiClient::Service).to receive(:published_services_by_deployment_environment)
          .with(deployment_environments: [])
          .and_return({})
      end

      it 'yields nothing' do
        expect(metadata_source.each_service_version.to_a).to be_empty
      end
    end

    context 'with custom injected service_api and settings_model' do
      let(:custom_api) { class_double(MetadataApiClient::Service) }
      let(:custom_settings_model) { class_double(ServiceConfiguration) }
      let(:custom_source) do
        described_class.new(
          batch_size: 10,
          deployment_environments: %w[test_env],
          service_api: custom_api,
          settings_model: custom_settings_model
        )
      end

      before do
        allow(custom_api).to receive(:published_services_by_deployment_environment)
          .with(deployment_environments: %w[test_env])
          .and_return({ 'custom-svc' => { versions: %w[v1] } })
        allow(custom_api).to receive(:published_services)
          .with(batch: [['custom-svc', { versions: %w[v1] }]])
          .and_return({ services: [service_1] })
        allow(custom_settings_model).to receive(:where).with(service_id: %w[service-1]).and_return([setting_1])
      end

      it 'uses injected dependencies correctly' do
        entries = custom_source.each_service_version.to_a
        expect(entries.size).to eq(1)
        expect(entries.first.service_id).to eq('service-1')
      end
    end

    context 'when service metadata contains symbol keys' do
      let(:service_symbol_keys) do
        double(
          id: 'service-sym',
          name: 'Symbol Service',
          metadata: {
            service_created_by: 'user-1',
            service_created_at: '2026-01-01',
            service_updated_at: '2026-01-02',
            items: [{ id: 'item-sym' }],
            metadata: [
              {
                id: 'v-sym',
                service_id: 'service-sym',
                data: { title: 'Symbol Form' },
                created_at: '2026-01-01T00:00:00Z',
                locale: 'en'
              }
            ]
          }
        )
      end

      before do
        allow(MetadataApiClient::Service).to receive(:published_services_by_deployment_environment)
          .with(deployment_environments: [])
          .and_return({ 'service-sym' => { versions: %w[v-sym] } })
        allow(MetadataApiClient::Service).to receive(:published_services)
          .with(batch: [['service-sym', { versions: %w[v-sym] }]])
          .and_return({ services: [service_symbol_keys] })
        allow(ServiceConfiguration).to receive(:where).with(service_id: %w[service-sym]).and_return([])
      end

      it 'handles symbol keys properly in service and version entries' do
        entry = metadata_source.each_service_version.first
        expect(entry.service_id).to eq('service-sym')
        expect(entry.service_created_by).to eq('user-1')
        expect(entry.items).to eq([{ id: 'item-sym' }])
        expect(entry.versions.first.version_id).to eq('v-sym')
        expect(entry.versions.first.metadata).to eq({ title: 'Symbol Form' })
      end
    end
  end
end
