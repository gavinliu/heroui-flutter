Pod::Spec.new do |s|
  s.name = 'heroui'
  s.version = '0.0.1'
  s.summary = 'UIKit backdrop blur for HeroUI Flutter.'
  s.homepage = 'https://github.com/gavinliu/heroui-flutter'
  s.license = { :type => 'Unspecified' }
  s.author = 'HeroUI Flutter contributors'
  s.source = { :path => '.' }
  s.source_files = 'heroui/Sources/heroui/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '13.0'
  s.swift_version = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
