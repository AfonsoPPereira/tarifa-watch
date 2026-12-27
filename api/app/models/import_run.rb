class ImportRun < ApplicationRecord
  # unchanged: the file is the one already imported, so nothing was done.
  enum :status, { running: "running", succeeded: "succeeded", unchanged: "unchanged", failed: "failed" }

  scope :today, -> { where(started_at: Time.current.all_day) }

  def self.start!
    create!(status: :running, started_at: Time.current)
  end

  def self.last_imported_checksum
    succeeded.order(:finished_at, :id).last&.checksum
  end

  # When the stored offers were last known to match ERSE's.
  def self.data_date
    where(status: [ :succeeded, :unchanged ]).maximum(:finished_at)&.to_date
  end

  def finish!(status, **attributes)
    update!(status:, finished_at: Time.current, **attributes)
  end
end
