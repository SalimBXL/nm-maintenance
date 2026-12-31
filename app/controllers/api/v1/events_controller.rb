module Api
  module V1
    class EventsController < BaseController
      include EventParams

      INCLUDES = %i[equipment performed_by].freeze

      # GET /api/v1/events
      # Filtres : status (par défaut : en attente ou en cours ; « all » pour toutes),
      # event_type, equipment_id, incident_id, department_id, mine=1.
      def index
        authorize Event
        scope = policy_scope(Event).filter_by(params, user: Current.user).includes(*INCLUDES).order(id: :desc)
        records, meta = paginate(scope)
        render_collection(records, meta) { |event| ApiSerializers.event(event, user: Current.user) }
      end

      # GET /api/v1/events/:id
      def show
        event = Event.includes(*INCLUDES).find(params.expect(:id))
        authorize event
        render json: { data: ApiSerializers.event(event, user: Current.user) }
      end

      # POST /api/v1/events
      # { "event": { equipment_id, incident_id, event_type, title, scheduled_on, performed_by_id, contractor } }
      # Un technicien ne peut créer d'intervention que sur un incident qui lui est assigné
      # (l'équipement et l'intervenant sont alors déduits).
      def create
        event = Event.new(create_params)
        event.equipment ||= event.incident&.equipment
        event.performed_by = Current.user if technician?
        authorize event

        if event.save
          render json: { data: ApiSerializers.event(event, user: Current.user) }, status: :created
        else
          render_validation_errors(event)
        end
      end

      # POST /api/v1/events/:id/start
      def start
        change_status('in_progress')
      end

      # POST /api/v1/events/:id/complete
      # { "event": { report (obligatoire), ended_at, started_at, downtime_minutes, cost_euros } }
      def complete
        change_status('completed')
      end

      # POST /api/v1/events/:id/cancel
      def cancel
        change_status('cancelled')
      end

      private

      def change_status(target)
        event = Event.find(params.expect(:id))
        authorize event, :transition?

        unless EventPolicy.new(Current.user, event).allowed_targets.include?(target)
          return render_error(:forbidden, 'forbidden', "Ce changement de statut n'est pas permis.")
        end

        if event.transition(target, user: Current.user, attributes: transition_attributes)
          render json: { data: ApiSerializers.event(event, user: Current.user) }
        else
          render_validation_errors(event)
        end
      end
    end
  end
end
