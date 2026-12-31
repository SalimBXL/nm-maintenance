module Api
  module V1
    class IncidentsController < BaseController
      include IncidentParams

      INCLUDES = %i[equipment reported_by assigned_to].freeze

      # GET /api/v1/incidents
      # Filtres : status (par défaut : ouverts ; « all » pour tous), severity,
      # equipment_id, department_id, mine=1. Pagination : page, per_page.
      def index
        authorize Incident
        scope = policy_scope(Incident).filter_by(params, user: Current.user).includes(*INCLUDES).order(id: :desc)
        records, meta = paginate(scope)
        render_collection(records, meta) { |incident| ApiSerializers.incident(incident, user: Current.user) }
      end

      # GET /api/v1/incidents/:id
      def show
        incident = Incident.includes(*INCLUDES).find(params.expect(:id))
        authorize incident
        render json: { data: ApiSerializers.incident(incident, user: Current.user) }
      end

      # POST /api/v1/incidents : { "incident": { equipment_id, description, severity, nature, detected_at } }
      def create
        incident = Incident.new(declaration_params)
        incident.reported_by = Current.user
        authorize incident

        if incident.declare(by: Current.user)
          render json: { data: ApiSerializers.incident(incident, user: Current.user) }, status: :created
        else
          render_validation_errors(incident)
        end
      end

      # POST /api/v1/incidents/:id/transition
      # { "to": "qualified", "comment": "...", "incident": { assigned_to_id, severity, ... } }
      def transition
        incident = Incident.find(params.expect(:id))
        authorize incident, :transition?
        target = params[:to].to_s

        unless IncidentPolicy.new(Current.user, incident).allowed_targets.include?(target)
          return render_error(:forbidden, 'forbidden', "Ce changement de statut n'est pas permis.")
        end

        if incident.transition(target, user: Current.user, comment: params[:comment], attributes: transition_attributes)
          render json: { data: ApiSerializers.incident(incident, user: Current.user) }
        else
          render_validation_errors(incident)
        end
      end
    end
  end
end
