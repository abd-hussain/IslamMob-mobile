require 'minitest/autorun'
require_relative 'test_ios_startup'

class IOSStartupTest < Minitest::Test
  def test_selects_an_available_iphone_on_the_requested_runtime
    phone = { 'deviceTypeIdentifier' => 'com.apple.CoreSimulator.SimDeviceType.iPhone-17',
              'isAvailable' => true, 'state' => 'Shutdown' }
    booted = phone.merge('state' => 'Booted')
    devices = {
      'com.apple.CoreSimulator.SimRuntime.iOS-27-0' => [phone, booted],
      'com.apple.CoreSimulator.SimRuntime.iOS-26-5' => [
        booted.merge('deviceTypeIdentifier' => 'com.apple.CoreSimulator.SimDeviceType.iPad-Pro'),
        booted.merge('isAvailable' => false), phone
      ]
    }
    assert_same booted, IOSStartup.iphone(devices, '27')
    assert_same phone, IOSStartup.iphone(devices, '26.5')
    assert_nil IOSStartup.iphone(devices, '26.4')
  end

  def test_only_accepts_two_passing_tests
    summary = { 'result' => 'Passed', 'totalTestCount' => 2, 'passedTests' => 2, 'skippedTests' => 0 }
    assert IOSStartup.both_passed?(summary)
    refute IOSStartup.both_passed?(summary.merge('result' => 'Failed'))
    refute IOSStartup.both_passed?(summary.merge('passedTests' => 1, 'skippedTests' => 1))
    refute IOSStartup.both_passed?(summary.merge('totalTestCount' => 0, 'passedTests' => 0))
  end

  def test_filters_match_the_runner_test_methods
    source = File.read(File.expand_path('../ios/RunnerTests/RunnerTests.swift', __dir__))
    assert_equal IOSStartup::TESTS.sort, source.scan(/func (test\w+)\(/).flatten.sort
  end
end
