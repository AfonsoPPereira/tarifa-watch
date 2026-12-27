class SavingsAlertJob < ApplicationJob
  # The mail server may be down for a while.
  retry_on StandardError, wait: :polynomially_longer, attempts: 8
  discard_on ActiveJob::DeserializationError # the home was deleted

  def perform(home)
    SavingsAlert.call(home)
  end
end
