class QuestsController < ApplicationController
  before_action :authenticate_ace!, except: %i[ index show ]
  before_action :require_posting_access!, only: %i[new create]
  before_action :set_quest, only: %i[ show edit update destroy ]
  before_action -> { require_manager! @quest }, only: %i[ edit update destroy ]

  def index
    @quests = Quest.visible_to(current_ace).unhidden_for(current_ace).includes(highlights: :achievement).order(:name)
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
    current_ace_quest_ids = current_ace.goals.pluck(:quest_id)
    available_quests = Quest.approved.unhidden_for(current_ace).where.not(id: current_ace_quest_ids)
    
    if available_quests.any?
      @quest = available_quests.order("RANDOM()").first
      @random_mode = true
      prepare_show_context
      render :show
    else
      @quest = Quest.approved.unhidden_for(current_ace).order("RANDOM()").first || Quest.approved.order("RANDOM()").first
      @random_mode = true
      
      if @quest
        prepare_show_context
        render :show
      else
        redirect_to quests_path, alert: "No quests available."
      end
    end
  end

  private
    def prepare_show_context
      @highlights = @quest.highlights.visible_to(current_ace).where(achievement: Achievement.visible_to(current_ace)).ordered.includes(achievement: :target).to_a
      @engagement_summary = Engagements::Summary.new([ @quest, *@highlights.map(&:achievement) ], current_ace)
    end

    def set_quest
      @quest = Quest.visible_to(current_ace).find(params.require(:id))
    end

    def quest_params
      params.require(:quest).permit(:name, :description)
    end
end
