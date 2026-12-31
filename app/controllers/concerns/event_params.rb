# Paramètres acceptés pour une intervention, communs à l'interface web et à l'API.
module EventParams
  extend ActiveSupport::Concern

  private

  def manager?
    Current.user.admin? || Current.user.technical_manager?
  end

  def technician?
    !manager? && Current.user.technician?
  end

  def create_params
    permitted = if manager?
                  %i[equipment_id incident_id event_type title scheduled_on performed_by_id contractor]
                else
                  %i[incident_id event_type title scheduled_on contractor]
                end
    params.expect(event: [*permitted])
  end

  # Champs saisissables lors d'un changement de statut (début, fin, rapport…).
  def transition_attributes
    params.fetch(:event, {}).permit(:started_at, :ended_at, :report, :downtime_minutes, :cost_euros, :contractor)
  end
end
