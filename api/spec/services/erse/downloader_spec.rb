require "rails_helper"

RSpec.describe Erse::Downloader do
  let(:settings_url) { "https://simuladorprecos.erse.pt/config/Settings.json" }
  let(:csv_path) { "https://simuladorprecos.erse.pt/Admin/csvs/20261227 073545 CSV.zip" }
  let(:zip_url) { "https://simuladorprecos.erse.pt/Admin/csvs/20261227%20073545%20CSV.zip" }

  def stub_settings(body = { csvPath: csv_path }.to_json)
    stub_request(:get, settings_url).to_return(body: body)
  end

  it "downloads the zip named in the settings, escaping spaces in its path" do
    stub_settings
    stub_request(:get, zip_url).to_return(body: "zip bytes")

    expect(described_class.call).to eq("zip bytes")
  end

  it "fails when the server answers with an error" do
    stub_request(:get, settings_url).to_return(status: 503)

    expect { described_class.call }.to raise_error(Erse::DownloadError, /Settings.json.*503/)
  end

  it "fails when the connection times out" do
    stub_request(:get, settings_url).to_timeout

    expect { described_class.call }.to raise_error(Erse::DownloadError, /Settings.json/)
  end

  it "fails when the settings are not JSON" do
    stub_settings("<html>maintenance</html>")

    expect { described_class.call }.to raise_error(Erse::DownloadError, /not valid JSON/)
  end

  it "fails when the settings have no csvPath" do
    stub_settings("{}")

    expect { described_class.call }.to raise_error(Erse::DownloadError, /csvPath/)
  end

  [ "https://example.com/offers.zip", "http://simuladorprecos.erse.pt/offers.zip" ].each do |url|
    it "refuses to download from #{url}" do
      stub_settings({ csvPath: url }.to_json)

      expect { described_class.call }.to raise_error(Erse::DownloadError, /unexpected location/)
    end
  end

  it "stops when the file is larger than the limit" do
    stub_settings
    stub_const("Erse::Downloader::MAX_BYTES", 100)
    stub_request(:get, zip_url).to_return(body: "x" * 101)

    expect { described_class.call }.to raise_error(Erse::DownloadError, /larger than/)
  end
end
