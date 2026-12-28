#!/usr/bin/env ruby
# Run on a Mac with this checkout's Flutter and CocoaPods dependencies prepared.
# Usage: ruby scripts/test_ios_startup.rb
require 'fileutils'
require 'json'
require 'open3'
require 'socket'
require 'tmpdir'

module IOSStartup
  TESTS = %w[testSceneDisplaysFlutterWithRegisteredPlugins testAdhanNotificationSetupAfterLaunch].freeze

  def self.iphone(devices, version)
    devices.select { |runtime, _| runtime.match?(/\.iOS-#{version.tr('.', '-')}(?:-|$)/) }
           .values.flatten
           .select { |device| device['isAvailable'] && device['deviceTypeIdentifier'].to_s.include?('.iPhone-') }
           .min_by { |device| device['state'] == 'Booted' ? 0 : 1 }
  end

  def self.both_passed?(summary)
    summary['result'] == 'Passed' && summary['totalTestCount'] == TESTS.size &&
      summary['passedTests'] == TESTS.size && summary['skippedTests'] == 0
  end

  def self.test_iphone(device, result)
    return false unless system(
      'xcodebuild', 'test', '-workspace', 'ios/Runner.xcworkspace', '-scheme', 'Runner',
      '-configuration', 'Debug', '-destination', "platform=iOS Simulator,id=#{device.fetch('udid')}",
      '-derivedDataPath', 'build/ios-startup/DerivedData', '-resultBundlePath', result,
      '-disableAutomaticPackageResolution', '-skipPackageUpdates', '-parallel-testing-enabled', 'NO',
      *TESTS.map { |test| "-only-testing:RunnerTests/RunnerTests/#{test}" }, 'CODE_SIGNING_ALLOWED=NO'
    )

    data, status = Open3.capture2('xcrun', 'xcresulttool', 'get', 'test-results', 'summary', '--path', result)
    status.success? && both_passed?(JSON.parse(data))
  end

  def self.run
    Dir.chdir(File.expand_path('..', __dir__))
    ENV['FLUTTER_SUPPRESS_ANALYTICS'] = 'true'
    ENV['CI'] = 'true'
    results = {}
    flutter = %w[fvm flutter]
    flags = %w[--no-pub --no-version-check]
    packages = File.file?('.dart_tool/package_config.json') && File.file?('.dart_tool/package_graph.json')
    results['Flutter analysis'] = packages ? system(*flutter, 'analyze', *flags) : nil
    warn 'Missing Flutter workspace package metadata.' unless packages
    begin
      socket = TCPServer.open('127.0.0.1', 0) { true }
    rescue SystemCallError => error
      warn "Flutter cannot open its local test socket. #{error.message}"
    end
    { 'App tests' => '.', 'Prayer tests' => 'utilities/islam_mob_adhan' }.each do |label, dir|
      results[label] = packages && socket ? system(*flutter, 'test', *flags, chdir: dir) : nil
    end

    missing = %w[ios/Flutter/Generated.xcconfig ios/Runner/GeneratedPluginRegistrant.m
                 ios/Pods/Pods.xcodeproj/project.pbxproj ios/Pods/Manifest.lock].reject { |path| File.file?(path) }
    warn "Missing iOS build files: #{missing.join(', ')}" unless missing.empty?
    pods_ready = missing.empty? && FileUtils.compare_file('ios/Podfile.lock', 'ios/Pods/Manifest.lock')
    warn 'The installed Pods do not match Podfile.lock.' if missing.empty? && !pods_ready
    output, errors, status = Open3.capture3('xcrun', 'simctl', 'list', 'devices', 'available', '--json')
    warn "Simulator discovery failed. #{errors.lines.first}" unless status.success?
    devices = status.success? ? JSON.parse(output).fetch('devices') : {}
    %w[27 26.5].each do |version|
      device = iphone(devices, version)
      warn "No accessible iPhone simulator for iOS #{version}." unless device
      results["iOS #{version}"] = nil
      next unless packages && pods_ready && device

      FileUtils.mkdir_p('build/ios-startup')
      path = Dir.mktmpdir("ios-#{version}-", 'build/ios-startup')
      bundle = File.join(path, 'Runner.xcresult')
      puts "iOS #{version} test report: #{bundle}"
      results["iOS #{version}"] = test_iphone(device, bundle)
    end
    labels = { true => 'passed', false => 'failed', nil => 'blocked' }
    results.each { |label, ok| puts "#{label} — #{labels.fetch(ok)}" }
    puts 'Verify plugin behaviour and scheduled adhan playback on a real iPhone separately.'
    results.values.all?
  end
end

exit(IOSStartup.run ? 0 : 1) if $PROGRAM_NAME == __FILE__
