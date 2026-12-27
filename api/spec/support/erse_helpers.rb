module ErseHelpers
  def erse_csv(name)
    file_fixture("erse/#{name}").read(encoding: "UTF-8")
  end

  # Zips like ERSE does: backslashes in the entry names.
  def erse_zip(conditions: erse_csv("CondComerciais.csv"), prices: erse_csv("Precos_ELEGN.csv"))
    entries = { 'csv\CondComerciais.csv' => conditions, 'csv\Precos_ELEGN.csv' => prices }.compact

    Zip::OutputStream.write_buffer do |zip|
      entries.each do |name, content|
        zip.put_next_entry(name)
        zip.write(content)
      end
    end.string
  end
end

RSpec.configure { |config| config.include ErseHelpers }
