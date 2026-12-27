module Erse
  # Typed access to the fields of a CSV row. Unexpected values raise, because a
  # silent default would end up as a wrong price on screen.
  class Row
    # Decimal comma. Very small values come in scientific notation: "2E-05".
    DECIMAL = /\A\d+(,\d+)?(E[+-]?\d+)?\z/
    DATE = %r{\A(\d{2})/(\d{2})/(\d{4})\z}

    def initialize(fields, location:)
      @fields = fields
      @location = location
    end

    def blank?(column) = @fields[column].blank?

    def text(column)
      @fields[column].presence&.strip || invalid(column, "text")
    end

    def optional_text(column) = @fields[column]&.strip.presence

    def decimal(column)
      value = @fields[column]
      invalid(column, "a decimal number") unless value&.match?(DECIMAL)

      BigDecimal(value.tr(",", "."))
    end

    def decimal_or_zero(column)
      blank?(column) ? BigDecimal(0) : decimal(column)
    end

    def optional_date(column)
      return if blank?(column)

      day, month, year = @fields[column].match(DATE)&.captures&.map(&:to_i)
      invalid(column, "a date") unless day && Date.valid_date?(year, month, day)

      Date.new(year, month, day)
    end

    # Translates a coded value, such as "S" or "N", using the given hash.
    def code(column, meanings)
      meanings.fetch(@fields[column]) { invalid(column, "one of #{meanings.keys.join(', ')}") }
    end

    def fail!(message)
      raise FormatError, "#{@location}: #{message}"
    end

    private

    def invalid(column, expected)
      fail!("#{column}: expected #{expected}, got #{@fields[column].inspect}")
    end
  end
end
