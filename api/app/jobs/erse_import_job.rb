class ErseImportJob < ApplicationJob
  def perform
    Erse::Import.daily
  end
end
