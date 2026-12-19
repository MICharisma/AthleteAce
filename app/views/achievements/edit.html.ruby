output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Editing achievement"
  html.div(class: "md:w-2/3 w-full") do
    html.h1(class: "font-bold text-4xl") { "Editing achievement" }
    concat render "form", achievement: @achievement
    concat link_to "Show this achievement", @achievement, class: "w-full sm:w-auto text-center mt-2 sm:mt-0 sm:ml-2 rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-50 inline-block font-medium"
    concat link_to "Back to achievements", achievements_path, class: "w-full sm:w-auto text-center mt-2 sm:mt-0 sm:ml-2 rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-50 inline-block font-medium"
  end
end
