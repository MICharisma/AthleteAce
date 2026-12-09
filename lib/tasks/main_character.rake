namespace :main_character do
  desc "Send figure names to MainCharacter and adopt the codes it assigns (needs main_character-client, MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN)"
  task sync_figures: :environment do
    sync = MainCharacterFigureSync.new
    counts = Hash.new(0)
    MainCharacterFigureSync.figures.find_each { |figure| counts[sync.call(figure).state] += 1 }
    puts MainCharacterSync::STATES.filter_map { |state| "#{state}: #{counts[state]}" if counts[state].positive? }.join(", ").presence || "No figures with athletic profiles."
  end

  desc "Adopt MainCharacter place codes for countries, states and cities, keeping AthleteAce's codes as aliases (needs main_character-client, MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN)"
  task sync_places: :environment do
    outcomes = MainCharacterPlaceSync.new.call
    outcomes.group_by { |outcome| outcome.record.class.name }.each do |model, group|
      puts "#{model}: " + group.group_by(&:state).map { |state, items| "#{state} #{items.size}" }.join(", ")
    end
    outcomes.reject { |outcome| %w[adopted unchanged].include?(outcome.state) }.each do |outcome|
      puts "  #{outcome.state} #{outcome.record.class.name} #{outcome.record.id} #{outcome.record.entity_code}: #{outcome.detail}"
    end
  end

  desc "Fetch the names MainCharacter authorizes for every figure into main_character_names (needs MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN, MAIN_CHARACTER_SCOPE)"
  task refresh_names: :environment do
    puts MainCharacterNames.new.revalidate.map { |purpose, result| "#{purpose}: #{result}" }.join(", ")
  end

  desc "Apply MainCharacter name changes from its event feed to main_character_names"
  task poll_names: :environment do
    puts MainCharacterNames.new.poll.map { |purpose, result| "#{purpose}: #{result}" }.join(", ")
  end
end
