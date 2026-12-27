module Erse
  # Imports one ERSE file and records the outcome in an ImportRun. The catalogue
  # changes in a single transaction, so a failed run leaves the last good data.
  class Import
    LOCK_ID = 20_261_227 # arbitrary, identifies this lock in PostgreSQL

    class << self
      # Returns nil without contacting ERSE if an import already started today,
      # even a failed one: ERSE is contacted at most once a day.
      def daily
        run = with_lock { ImportRun.start! unless ImportRun.today.exists? }
        new(run).call { Downloader.call } if run
      end

      def from_file(path)
        new(ImportRun.start!).call { File.binread(path) }
      end

      # Two imports at once would both see the same current prices.
      def with_lock
        ApplicationRecord.transaction do
          ApplicationRecord.connection.execute("SELECT pg_advisory_xact_lock(#{LOCK_ID})")
          yield
        end
      end
    end

    def initialize(run)
      @run = run
    end

    # The block returns the bytes of the zip.
    def call
      bytes = yield
      @run.checksum = Digest::SHA256.hexdigest(bytes)
      self.class.with_lock { import(bytes) }
      @run
    rescue StandardError => error
      @run.finish!(:failed, error: "#{error.class}: #{error.message}", offers_count: nil, prices_count: nil)
      raise
    end

    private

    def import(bytes)
      return @run.finish!(:unchanged) if @run.checksum == ImportRun.last_imported_checksum

      feed = HouseholdSelection.call(Parser.call(bytes))
      CatalogUpdate.call(feed, on: Date.current)
      @run.finish!(:succeeded, offers_count: feed.offers.size, prices_count: feed.prices.size)
    end
  end
end
