# Pagination commune à l'interface web et à l'API.
# Retourne les enregistrements de la page demandée (?page=) et ses métadonnées.
module Pagination
  extend ActiveSupport::Concern

  PER_PAGE = 50

  private

  def paginate(scope, per_page: PER_PAGE)
    total = scope.count
    total_pages = [(total / per_page.to_f).ceil, 1].max
    page = params[:page].to_i.clamp(1, total_pages)

    records = scope.limit(per_page).offset((page - 1) * per_page)
    [records, { page: page, per_page: per_page, total: total, total_pages: total_pages }]
  end
end
