module Api
  module V1
    class EquipmentsController < BaseController
      INCLUDES = [{ equipment_model: %i[manufacturer category] }, { location: :department }].freeze

      # GET /api/v1/equipments
      # Filtres : department_id, location_id, category_id, status, q (code, n° de série,
      # modèle, fabricant), archived=1. Pagination : page, per_page.
      def index
        authorize Equipment
        records, meta = paginate(policy_scope(Equipment).filter_by(params).includes(*INCLUDES).order(:code))
        render_collection(records, meta) { |equipment| ApiSerializers.equipment(equipment) }
      end

      # GET /api/v1/equipments/:id
      def show
        equipment = Equipment.includes(*INCLUDES).find(params.expect(:id))
        authorize equipment
        render json: { data: ApiSerializers.equipment(equipment) }
      end
    end
  end
end
