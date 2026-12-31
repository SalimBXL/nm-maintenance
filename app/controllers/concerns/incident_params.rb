# Paramètres acceptés pour un incident, communs à l'interface web et à l'API.
module IncidentParams
  extend ActiveSupport::Concern

  private

  def declaration_params
    params.expect(incident: %i[equipment_id description severity nature detected_at])
  end

  # Champs modifiables pendant un changement de statut, selon le rôle.
  def transition_attributes
    permitted = if Current.user.admin? || Current.user.technical_manager?
                  %i[severity nature assigned_to_id mandatory_declaration root_cause corrective_action]
                else
                  %i[corrective_action]
                end
    params.fetch(:incident, {}).permit(*permitted)
  end
end
