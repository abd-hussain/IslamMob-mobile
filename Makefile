# FLAVOR=prod is the app in the stores (com.islammob.app). FLAVOR=dev is the testers' app (com.islammob.app.dev).
FLAVOR ?= prod
FLUTTER ?= flutter
export FLAVOR

# What a build is told, from the environment. Empty leaves that part off: docs/invite-links.md.
# "$$" keeps the values out of the printed command.
DART_DEFINES = --dart-define=ISLAMMOB_SERVER_URL="$$ISLAMMOB_SERVER_URL" --dart-define=APPSFLYER_KEY="$$APPSFLYER_KEY" --dart-define=APPSFLYER_IOS_APP_ID="$$APPSFLYER_IOS_APP_ID"

build-android:
	@echo "╠ Updating build number with current date (unified format)..."
	./scripts/update_build_date.sh
	@echo "╠ Building the $(FLAVOR) AAB with Flutter..."
	$(FLUTTER) build appbundle --release --flavor $(FLAVOR) $(DART_DEFINES)

upload-android:
	cd android && bundle install
	@echo "╠ Sending the $(FLAVOR) Android build to Google Play..."
	cd android/fastlane && bundle exec fastlane deploy
	@echo "╠ FINISHED ╠"

deploy-android: build-android upload-android

deploy-ios:
	@echo "╠ Updating build number with current date (unified format)..."
	./scripts/update_build_date.sh
	@echo "╠ Sending the $(FLAVOR) iOS build to TestFlight..."
	cd ios/fastlane && bundle update cocoapods
	@echo "╠ cocoapods updated"
	cd ios/fastlane && bundle install
	@echo "╠ bundle installed"
	cd ios/fastlane && bundle exec fastlane deploy
	@echo "╠ FINISHED ╠"

update-build-date:
	@echo "╠ Updating build number with current date (unified format)..."
	./scripts/update_build_date.sh
	@echo "╠ Build number updated ╠"

test:
	$(FLUTTER) test

deploy: deploy-android deploy-ios

.PHONY: build-android upload-android deploy-android deploy-ios update-build-date test deploy
