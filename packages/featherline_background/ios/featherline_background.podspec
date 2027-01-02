Pod::Spec.new do |s|
  s.name             = 'featherline_background'
  s.version          = '0.1.0'
  s.summary          = 'Time to finish what is under way when a Featherline app is left.'
  s.description      = <<-DESC
Asks iOS for a little more time when the app is left while a call to a server
is still under way, and gives it back when the call is over.
                       DESC
  s.homepage         = 'https://featherline.puffpuff.dev'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'The Featherline Authors' => 'hello@puffpuff.dev' }
  s.source           = { :path => '.' }
  s.source_files = 'featherline_background/Sources/featherline_background/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
