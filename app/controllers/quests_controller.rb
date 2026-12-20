class QuestsController < ApplicationController
  before_action :authenticate_ace!, except: %i[ index show ]
  before_action :require_posting_access!, only: %i[new create]
  before_action :set_quest, only: %i[ show edit update destroy ]
  before_action -> { require_manager! @quest }, only: %i[ edit update destroy ]

  def index
    @quests = Quest.visible_to(current_ace).unhidden(current_ace).includes(highlights: :achievement).order(:name)
    @quest_goals = current_ace ? current_ace.goals.where(quest: @quests).includes(quest: { highlights: :achievement }).index_by(&:quest_id) : {}
    @quest_participant_counts = Goal.where(quest: @quests).group(:quest_id).distinct.count(:ace_id)
    @engagement_summary = Engagements::Summary.new(@quests, current_ace)
  end

  def show
    prepare_show_context
  end

  def new
    @quest = Quest.new
  end

  def edit
  end

  def create
    @quest = current_ace.created_quests.new(quest_params)

    respond_to do |format|
      if @quest.save
        format.html { redirect_to @quest, notice: "Quest was successfully created." }
        format.json { render :show, status: :created, location: @quest }
      else
        format.html { render :new, status: :unprocessable_content }
        format.json { render json: @quest.errors, status: :unprocessable_content }
      end
    end
  end

  def update
    @quest.moderation_editor = current_ace
    respond_to do |format|
      if @quest.update(quest_params)
        format.html { redirect_to @quest, notice: "Quest was successfully updated." }
        format.json { render :show, status: :ok, location: @quest }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.json { render json: @quest.errors, status: :unprocessable_content }
      end
    end
  end

  def destroy
    @quest.destroy

    respond_to do |format|
      format.html { redirect_to quests_url, notice: "Quest was successfully destroyed." }
      format.json { head :no_content }
    end
  end
  
  def random
    visible = Quest.approved.unhidden(current_ace)
    unstarted = visible.where.not(id: current_ace.goals.select(:quest_id))
    @quest = discover(unstarted) || discover(visible) || discover(Quest.approved)
    return redirect_to quests_path, alert: "No quests available." unless @quest

    @random_mode = true
    prepare_show_context
    render :show
  end

  private
    # Discovery and the quest you just started share a panel.
    def results_frame_id
      "quest-overview"
    end

    # Two candidates let Next avoid a repeat without excluding the only quest.
    def discover(scope)
      candidates = scope.shuffled.limit(2).to_a
      candidates.find { it.id != params[:previous] } || candidates.first
    end

    def prepare_show_context
      @highlights = @quest.highlights_visible_to(current_ace)
      @engagement_summary = Engagements::Summary.new([ @quest, *@highlights.map(&:achievement) ], current_ace)
    end

    def set_quest
      @quest = Quest.visible_to(current_ace).find(params.require(:id))
    end

    def quest_params
      params.require(:quest).permit(:name, :description)
    end
end
