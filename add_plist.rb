require 'xcodeproj'
project_path = 'ios/Runner.xcodeproj'
project = Xcodeproj::Project.open(project_path)
target = project.targets.find { |t| e = t.name; e == 'Runner' }
group = project.main_group.find_subpath(File.join('Runner'), true)
file_ref = group.new_file('GoogleService-Info.plist')
target.add_resources([file_ref])
project.save
