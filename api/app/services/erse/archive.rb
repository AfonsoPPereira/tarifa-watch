module Erse
  # Reads files from the zip by base name: ERSE stores them as "csv\Name.csv".
  class Archive
    MAX_FILE_BYTES = 50 * 1024 * 1024 # the largest real file has about 2 MB

    def initialize(bytes)
      @bytes = bytes
    end

    def read(name)
      Zip::File.open_buffer(StringIO.new(@bytes)) do |zip|
        entry = zip.entries.find { |candidate| candidate.name.split(%r{[\\/]}).last == name }
        raise FormatError, "#{name} is missing from the zip" unless entry
        raise FormatError, "#{name} is too large: #{entry.size} bytes" if entry.size > MAX_FILE_BYTES

        return entry.get_input_stream.read
      end
    rescue Zip::Error, Zlib::Error
      raise FormatError, "not a valid zip file"
    end
  end
end
