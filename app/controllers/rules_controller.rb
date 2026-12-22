class RulesController < ApplicationController
  def index
    @rules = Rule.by_priority

    respond_to do |format|
      format.json { render json: @rules }
      format.html { render :index }
    end
  end
end
