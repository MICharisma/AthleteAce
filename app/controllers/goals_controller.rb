class GoalsController < ApplicationController
  before_action :authenticate_ace!
  before_action :set_goal, only: [:show, :update, :destroy]
  before_action :set_quest, only: [:create]

  def index
    @goals = current_ace.goals.with_approved_quest.includes(:quest)
    @required_counts = Highlight.approved.with_approved_achievement.required
      .where(quest_id: @goals.map(&:quest_id)).group(:quest_id).count
  end

  def show
    @goal.goal_achievements.load
    @goal_entries = @goal.goal_achievements.index_by(&:achievement_id)
    highlights = @goal.quest.highlights.approved.with_approved_achievement.ordered.includes(achievement: :target).to_a
    @required_highlights, @optional_highlights = highlights.partition(&:required?)
    @engagement_summary = Engagements::Summary.new([ @goal.quest, *@required_highlights.map(&:achievement), *@optional_highlights.map(&:achievement) ], current_ace)
  end

  def create
    @goal = current_ace.adopt_quest(@quest)

    respond_to do |format|
      if @goal.persisted?
        if params[:return_to] == "card"
          format.turbo_stream do
            @quest_goals = { @quest.id => @goal }
            @engagement_summary = Engagements::Summary.new([ @quest ], current_ace)
            render turbo_stream: turbo_stream.replace(@quest, partial: "quests/quest",
              locals: { quest: @quest, message: t(".success") })
          end
        end
        format.html { redirect_to @goal.quest, notice: t(".success") }
        format.json { render :show, status: :created, location: @goal }
      else
        format.html { redirect_to @quest, alert: "Unable to adopt this quest: #{@goal.errors.full_messages.join(', ')}" }
        format.json { render json: @goal.errors, status: :unprocessable_content }
      end
    end
  end

  def update
    respond_to do |format|
      if @goal.update(goal_params)
        format.html { redirect_to @goal, notice: "Goal was successfully updated." }
        format.json { render :show, status: :ok, location: @goal }
      else
        format.html { redirect_to @goal, status: :see_other, alert: "Unable to update goal: #{@goal.errors.full_messages.to_sentence}" }
        format.json { render json: @goal.errors, status: :unprocessable_content }
      end
    end
  end

  def destroy
    @goal.destroy

    respond_to do |format|
      format.html do
        destination = turbo_frame_request_id == "my-goals" ? goals_path : quests_path
        redirect_to destination, status: :see_other, notice: "You've abandoned the quest."
      end
      format.json { head :no_content }
    end
  end

  private
    def set_goal
      @goal = current_ace.goals.with_approved_quest.find(params[:id])
    end

    def set_quest
      @quest = Quest.approved.find(params[:quest_id])
    end

    def goal_params
      params.require(:goal).permit(:status, :progress)
    end
end
