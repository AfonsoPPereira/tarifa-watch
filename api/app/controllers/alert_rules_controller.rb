class AlertRulesController < ApplicationController
  def update
    home = current_user.homes.find(params[:home_id])
    # Locks the home, so that two requests cannot both insert a rule.
    rule = home.with_lock do
      (home.alert_rule || home.build_alert_rule).tap { |rule| rule.update(params.permit(:min_yearly_saving, :active)) }
    end

    rule.errors.any? ? render_errors(rule) : head(:no_content)
  end
end
