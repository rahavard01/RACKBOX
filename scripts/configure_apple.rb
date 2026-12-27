require 'xcodeproj'
require 'fileutils'
os = ARGV.fetch(0)
ios = os == 'ios'
abort unless ios || os == 'macos'
bundle = 'com.rahavard01.rackbox'
group = ios ? "group.#{bundle}" : "$(TeamIdentifierPrefix)#{bundle}.overview"
version, build = File.read('pubspec.yaml').match(/^version: ([.0-9]+)\+(\d+)/).captures
deployment = ios ? '15.0' : '12.0'
project = Xcodeproj::Project.open("#{os}/Runner.xcodeproj")
app = project.targets.find { |t| t.name == 'Runner' }
abort 'Use a fresh runner' if project.targets.any? { |t| t.name == 'RackOverview' }
folder = "#{os}/RackOverview"
FileUtils.mkdir_p folder
file = ios ? 'AppDelegate.swift' : 'MainFlutterWindow.swift'
FileUtils.cp("native/apple/#{file}", "#{os}/Runner/#{file}")
FileUtils.cp("native/apple/Overview.swift","#{folder}/Overview.swift")
plist = Xcodeproj::Plist
info = "#{os}/Runner/Info.plist"
values = plist.read_from_path(info).merge(
  'RackGroup'=>group, 'CFBundleDisplayName'=>'RACKBOX','CFBundleName'=>'RACKBOX',
  'NSLocalNetworkUsageDescription'=>'Connect to servers you add on your local network for SSH, file transfers and monitoring.'
)
values['NSFaceIDUsageDescription']='Unlock RACKBOX to protect your server profiles and terminals.' if ios
plist.write_to_path(values,info)
common = {'com.apple.security.application-groups'=>[group]}
common['com.apple.security.app-sandbox']=true unless ios
plist.write_to_path(common,"#{folder}/Overview.entitlements")
if ios
  plist.write_to_path(common.merge('keychain-access-groups'=>['$(AppIdentifierPrefix)$(PRODUCT_BUNDLE_IDENTIFIER)']),"ios/Runner/Runner.entitlements")
else
  path='macos/Runner/Configs/AppInfo.xcconfig'
  File.write(path,File.read(path).sub(/^PRODUCT_NAME = .+$/, 'PRODUCT_NAME = RACKBOX').sub(/^PRODUCT_BUNDLE_IDENTIFIER = .+$/, "PRODUCT_BUNDLE_IDENTIFIER = #{bundle}"))
  Dir['macos/Runner/*.entitlements'].each do |ent|
    plist.write_to_path(plist.read_from_path(ent).merge(common).merge(
      'com.apple.security.network.client'=>true, 'com.apple.security.network.server'=>true,
      'com.apple.security.files.user-selected.read-write'=>true,
      'keychain-access-groups'=>['$(AppIdentifierPrefix)$(PRODUCT_BUNDLE_IDENTIFIER)']
    ),ent)
  end
end
key = ios ? 'IPHONEOS_DEPLOYMENT_TARGET' : 'MACOSX_DEPLOYMENT_TARGET'
project.build_configurations.each { |c| c.build_settings[key]=deployment }
app.build_configurations.each do |c|
  c.build_settings[key]=deployment
  c.build_settings['PRODUCT_BUNDLE_IDENTIFIER']=bundle
  c.build_settings['CODE_SIGN_ENTITLEMENTS']='Runner/Runner.entitlements' if ios
end
ext=project.new_target(:app_extension,'RackOverview',ios ? :ios : :osx,deployment)
ext.build_configurations.each do |config|
  config.build_settings.merge!({
    'PRODUCT_BUNDLE_IDENTIFIER'=>"#{bundle}.overview",'PRODUCT_NAME'=>'RackOverview',
    'SWIFT_VERSION'=>'5.0','SKIP_INSTALL'=>'YES','INFOPLIST_FILE'=>'RackOverview/Info.plist',
    'APPLICATION_EXTENSION_API_ONLY'=>'YES','CODE_SIGN_ENTITLEMENTS'=>'RackOverview/Overview.entitlements',
    'CURRENT_PROJECT_VERSION'=>build,'MARKETING_VERSION'=>version,
    'LD_RUNPATH_SEARCH_PATHS'=>ios ? '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks' : '$(inherited) @executable_path/../Frameworks @executable_path/../../../../Frameworks'
  })
  config.build_settings['TARGETED_DEVICE_FAMILY']='1,2' if ios
end
entries={'CFBundleName'=>'RackOverview','CFBundleDisplayName'=>'RACKBOX',
  'CFBundleIdentifier'=>'$(PRODUCT_BUNDLE_IDENTIFIER)','CFBundleExecutable'=>'$(EXECUTABLE_NAME)',
  'CFBundlePackageType'=>'XPC!','CFBundleInfoDictionaryVersion'=>'6.0',
  'CFBundleVersion'=>build,'CFBundleShortVersionString'=>version,'RackGroup'=>group,
  'NSExtension'=>{'NSExtensionPointIdentifier'=>'com.apple.widgetkit-extension'}}
entries['LSMinimumSystemVersion']=deployment unless ios
plist.write_to_path(entries,"#{folder}/Info.plist")
ref=project.main_group.new_group('RackOverview','RackOverview').new_file('Overview.swift')
ext.source_build_phase.add_file_reference(ref)
app.add_dependency(ext)
phase=app.new_copy_files_build_phase('Embed App Extensions')
phase.symbol_dst_subfolder_spec=:plug_ins
phase.add_file_reference(ext.product_reference).settings={'ATTRIBUTES'=>['RemoveHeadersOnCopy']}
app.build_phases.delete(phase)
app.build_phases.insert(app.build_phases.index(app.resources_build_phase)+1,phase)
project.save
