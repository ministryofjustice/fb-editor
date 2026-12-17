class DestroyOrphanPublishServices < ActiveRecord::Migration[8.1]
  def change
    orphan_service_ids = ["94866968-ddb1-4f30-a190-6fc821ecef73", "32619c9f-7abf-4586-b4dd-ffc2926fb8c7"]
    PublishService.where(service_id: orphan_service_ids).destroy_all
  end
end
