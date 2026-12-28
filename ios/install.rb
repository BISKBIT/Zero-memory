require 'xcodeproj'
require 'fileutils'

project = Xcodeproj::Project.open('ZeroMemory.xcodeproj')
target = project.targets.find { |t| t.name == 'ZeroMemory' }
FileUtils.cp_r(File.join(__dir__, 'Memory.icon'), '.')
icon = project.main_group.new_file('Memory.icon')
icon.last_known_file_type = 'folder.iconcomposer.icon'
target.resources_build_phase.add_file_reference(icon)
target.build_configurations.each do |config|
  config.build_settings['ASSETCATALOG_COMPILER_APPICON_NAME'] = 'Memory'
end
project.save
