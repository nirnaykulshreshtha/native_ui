#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint native_ui_kit.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'native_ui_kit'
  s.version          = '0.1.0'
  s.summary          = 'Native Flutter UI design system powered by SwiftUI + Liquid Glass on iOS and Jetpack Compose + Material 3 Expressive on Android.'
  s.description      = <<-DESC
Native Flutter UI design system library rendering SwiftUI with Apple Liquid Glass on iOS and Jetpack Compose with Material 3 Expressive on Android.
                       DESC
  s.homepage         = 'https://github.com/nativeui/native_ui_kit'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'native_ui_kit' => 'maintainers@nativeui.dev' }
  s.source           = { :path => '.' }
  s.source_files = 'native_ui_kit/Sources/native_ui_kit/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information, see
  # https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'native_ui_kit_privacy' => ['native_ui_kit/Sources/native_ui_kit/PrivacyInfo.xcprivacy']}
end
