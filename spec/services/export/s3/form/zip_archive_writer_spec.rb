require 'rails_helper'
require 'zip'

RSpec.describe Export::S3::Form::ZipArchiveWriter do
  subject(:writer) { described_class.new }

  let(:tempfile) { Tempfile.new(['test_archive', '.zip']) }
  let(:zip_path) { tempfile.path }

  after do
    tempfile.close
    tempfile.unlink
  end

  describe '#write' do
    context 'when services list is empty' do
      it 'raises EmptyArchiveError and removes the empty file' do
        expect {
          writer.write(zip_path, [])
        }.to raise_error(Export::S3::Form::ZipArchiveWriter::EmptyArchiveError, 'No version metadata files were generated')

        expect(File.exist?(zip_path)).to be(false)
      end
    end

    context 'when services are present' do
      let(:setting_record) do
        double(as_json: { 'name' => 'SERVICE_NAME', 'value' => 'Test Service' })
      end

      let(:version_1) do
        Export::S3::Form::MetadataSource::VersionEntry.new(
          version_id: 'v1',
          service_id: 'service-1',
          metadata: { 'title' => 'Form 1' },
          created_at: '2026-11-02T12:00:00Z',
          locale: 'en'
        )
      end

      let(:version_2) do
        Export::S3::Form::MetadataSource::VersionEntry.new(
          version_id: 'v2/invalid:id',
          service_id: 'service-1',
          metadata: { 'title' => 'Form 2' },
          created_at: '2026-11-03T14:30:00Z',
          locale: 'cy'
        )
      end

      let(:service_entry) do
        Export::S3::Form::MetadataSource::ServiceEntry.new(
          service_id: 'service/1',
          service_name: 'Test Service',
          settings: [setting_record],
          items: [{ 'id' => 'item-1' }],
          versions: [version_1, version_2]
        )
      end

      it 'creates a zip archive containing service.json, settings.json, items.json and version files' do
        result = writer.write(zip_path, [service_entry])
        expect(result).to eq(zip_path)

        Zip::File.open(zip_path) do |zip|
          entries = zip.entries.map(&:name)
          expect(entries).to contain_exactly(
            'service_1/service.json',
            'service_1/settings.json',
            'service_1/items.json',
            'service_1/version_20261102T120000_en__v1.json',
            'service_1/version_20261103T143000_cy__v2_invalid_id.json'
          )

          service_content = JSON.parse(zip.read('service_1/service.json'))
          expect(service_content).to eq({ 'id' => 'service/1', 'name' => 'Test Service', 'created_by' => nil, 'created_at' => nil, 'updated_at' => nil })

          settings_content = JSON.parse(zip.read('service_1/settings.json'))
          expect(settings_content).to eq([{ 'name' => 'SERVICE_NAME', 'value' => 'Test Service' }])

          items_content = JSON.parse(zip.read('service_1/items.json'))
          expect(items_content).to eq([{ 'id' => 'item-1' }])

          version_1_content = JSON.parse(zip.read('service_1/version_20261102T120000_en__v1.json'))
          expect(version_1_content).to eq({ 'title' => 'Form 1' })
        end
      end

      it 'handles services without optional settings, items, or versions' do
        minimal_service = Export::S3::Form::MetadataSource::ServiceEntry.new(
          service_id: 'min-service',
          service_name: 'Minimal Service',
          settings: nil,
          items: nil,
          versions: nil
        )

        writer.write(zip_path, [minimal_service])

        Zip::File.open(zip_path) do |zip|
          entries = zip.entries.map(&:name)
          expect(entries).to contain_exactly('min-service/service.json')
        end
      end

      it 'handles versions with nil or invalid created_at gracefully' do
        frozen_time = Time.zone.parse('2026-12-04T12:00:00Z')
        travel_to frozen_time do
          version_nil_date = Export::S3::Form::MetadataSource::VersionEntry.new(
            version_id: 'v-nil',
            service_id: 'service-nil-date',
            metadata: { 'title' => 'Nil Date Form' },
            created_at: nil,
            locale: 'en',
            deployment_environments: 'production'
          )
          version_invalid_date = Export::S3::Form::MetadataSource::VersionEntry.new(
            version_id: 'v-invalid',
            service_id: 'service-nil-date',
            metadata: { 'title' => 'Invalid Date Form' },
            created_at: 'not-a-date',
            locale: 'en',
            deployment_environments: 'production'
          )
          service = Export::S3::Form::MetadataSource::ServiceEntry.new(
            service_id: 'service-nil-date',
            service_name: 'Nil Date Service',
            versions: [version_nil_date, version_invalid_date]
          )

          writer.write(zip_path, [service])

          Zip::File.open(zip_path) do |zip|
            entries = zip.entries.map(&:name)
            expect(entries).to contain_exactly(
              'service-nil-date/service.json',
              'service-nil-date/version_20261204T120000_en_production_v-nil.json',
              'service-nil-date/version_20261204T120000_en_production_v-invalid.json'
            )
          end
        end
      end
    end
  end
end
