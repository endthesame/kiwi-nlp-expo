require 'json'

package = JSON.parse(File.read(File.join(__dir__, '..', 'package.json')))

Pod::Spec.new do |s|
  s.name = 'KiwiExpo'
  s.version = package['version']
  s.summary = package['description']
  s.license = { :type => 'Apache-2.0', :file => '../LICENSE' }
  s.authors = 'Kiwi Expo contributors'
  # Expo autolinking installs this pod from the local npm package.
  s.homepage = package.fetch('homepage', 'https://github.com/bab2min/Kiwi')
  s.source = { :git => package.fetch('repository', {}).fetch('url', ''), :tag => "v#{s.version}" }
  s.platform = :ios, '16.4'
  s.swift_version = '5.9'
  s.source_files = '*.swift'
  s.static_framework = true
  s.dependency 'ExpoModulesCore'
  s.vendored_frameworks = 'Vendor/KiwiCore.xcframework'
  s.libraries = 'c++', 'z'
  if File.directory?(File.join(__dir__, 'Resources/KiwiExpoModel.bundle'))
    s.resources = 'Resources/KiwiExpoModel.bundle'
  end
end
