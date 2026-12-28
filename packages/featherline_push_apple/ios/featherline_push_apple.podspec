Pod::Spec.new do |s|
  s.name             = 'featherline_push_apple'
  s.version          = '0.1.0'
  s.summary          = 'Push notifications for Featherline straight from Apple.'
  s.description      = <<-DESC
Registers the device with Apple's push service and reports the device token,
arriving pushes and taps to Featherline.
                       DESC
  s.homepage         = 'https://featherline.puffpuff.dev'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'The Featherline Authors' => 'hello@puffpuff.dev' }
  s.source           = { :path => '.' }
  s.source_files = 'featherline_push_apple/Sources/featherline_push_apple/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
