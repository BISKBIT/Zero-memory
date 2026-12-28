require 'xcodeproj'
p = Xcodeproj::Project.open('ZeroMemory.xcodeproj')
app = p.targets.find { |t| t.name == 'ZeroMemory' }
ui = p.new_target(:ui_test_bundle, 'Rotation', :ios, '16.0')
ui.add_dependency(app)
ui.add_file_references([p.main_group.new_file('Rotation.swift')])
ui.build_configurations.each do |c|
  c.build_settings.merge!({'TEST_TARGET_NAME'=>'ZeroMemory','GENERATE_INFOPLIST_FILE'=>'YES',
    'PRODUCT_BUNDLE_IDENTIFIER'=>'org.zeromemory.rotation','SWIFT_VERSION'=>'5.0',
    'TARGETED_DEVICE_FAMILY'=>'1,2'})
end
p.save
scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(app,ui,launch_target: true)
scheme.save_as(p.path,'Orientation',true)
