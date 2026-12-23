# Adds a file inside the app folder to the app target's "Copy Bundle Resources" (used for GoogleService-Info.plist,
# which comes from the FIREBASE_PLIST_B64 secret on the runner and never lives in a repository).
# usage: ruby ci/add_resource.rb OtoSanayi.xcodeproj OtoSanayi/GoogleService-Info.plist
require 'xcodeproj'

project_path, file_path = ARGV
project = Xcodeproj::Project.open(project_path)
target = project.targets.find { |t| t.name == 'OtoSanayi' } || project.targets.first
dir, name = File.split(file_path)
group = project.main_group.find_subpath(dir, true)
group.set_source_tree('<group>')
group.set_path(dir) if group.path.nil? && group.name.nil?
ref = group.files.find { |f| f.path == name } || group.new_reference(name)
unless target.resources_build_phase.files_references.include?(ref)
  target.resources_build_phase.add_file_reference(ref, true)
end
project.save
puts "#{file_path} added to #{target.name} resources"
