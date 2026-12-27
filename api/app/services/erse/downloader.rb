require "net/http"

module Erse
  # Returns the bytes of the current offers zip. The file name changes with each
  # publication, so its address is read from the simulator's settings first.
  #
  # Callers must not run this more than once a day.
  class Downloader
    HOST = "simuladorprecos.erse.pt"
    SETTINGS_URI = URI("https://#{HOST}/config/Settings.json").freeze
    MAX_BYTES = 20 * 1024 * 1024 # the real file has about 160 KB

    def self.call = new.call

    def call
      get(zip_uri)
    end

    private

    def zip_uri
      path = JSON.parse(get(SETTINGS_URI)).fetch("csvPath")
      uri = URI(path.gsub(" ", "%20"))
      return uri if uri.scheme == "https" && uri.host == HOST

      raise DownloadError, "csvPath points to an unexpected location: #{path}"
    rescue JSON::ParserError
      raise DownloadError, "#{SETTINGS_URI} is not valid JSON"
    rescue KeyError, NoMethodError, TypeError, URI::InvalidURIError
      raise DownloadError, "#{SETTINGS_URI} has no usable csvPath"
    end

    def get(uri)
      body = +"".b
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 30) do |http|
        http.request_get(uri.request_uri) do |response|
          raise DownloadError, "#{uri} answered #{response.code}" unless response.is_a?(Net::HTTPOK)

          response.read_body do |chunk|
            body << chunk
            raise DownloadError, "#{uri} is larger than #{MAX_BYTES} bytes" if body.bytesize > MAX_BYTES
          end
        end
      end
      body
    rescue SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError, EOFError, Net::ProtocolError => error
      raise DownloadError, "#{uri} failed: #{error.class}: #{error.message}"
    end
  end
end
