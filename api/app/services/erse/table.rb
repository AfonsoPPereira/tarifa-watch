require "csv"

module Erse
  # One CSV file. Yields rows that know their line, so errors can point at it.
  class Table
    BOM = "\uFEFF"

    def initialize(name, bytes, columns:)
      @name = name
      @text = bytes.dup.force_encoding(Encoding::UTF_8)
      raise FormatError, "#{name}: not valid UTF-8" unless @text.valid_encoding?

      @text = @text.delete_prefix(BOM)
      @columns = columns
    end

    def map
      # ERSE does not quote fields: a quotation mark is part of the text.
      csv = CSV.new(@text, col_sep: ";", quote_char: nil, headers: true, skip_blanks: true)
      rows = csv.each.map do |fields|
        check_columns(csv.headers)
        row = Row.new(fields, location: "#{@name} line #{csv.lineno}")
        check_size(row, expected: csv.headers.size, line: csv.line)
        yield row
      end
      raise FormatError, "#{@name}: no rows" if rows.empty?

      rows
    end

    private

    def check_columns(headers)
      missing = @columns - headers
      raise FormatError, "#{@name}: missing columns: #{missing.join(', ')}" if missing.any?
    end

    # CSV pads short rows with nil, which would hide a truncated file.
    def check_size(row, expected:, line:)
      size = line.count(";") + 1
      row.fail!("expected #{expected} fields, got #{size}") unless size == expected
    end
  end
end
