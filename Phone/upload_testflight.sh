#!/bin/zsh
# Builds Squeaky for App Store Connect and uploads it for TestFlight (0.34.22).
# The version comes from Sources/SqueakyCore/Version.swift; the build number is
# a plain count of uploads (2.0.0): CURRENT_PROJECT_VERSION in the Xcode
# project, raised by one here on every upload. Signing and the upload
# go through the Apple ID signed in to Xcode: no key or token.
#   Phone/upload_testflight.sh          archive and upload
#   ARCHIVE_ONLY=1 Phone/upload_testflight.sh   archive only
set -e
cd "${0:A:h}/.."
version=$(sed -nE 's/.*appVersion = "([^"]+)".*/\1/p' Sources/SqueakyCore/Version.swift)
project=Phone/Squeaky.xcodeproj/project.pbxproj
build=$(( $(sed -n 's/.*CURRENT_PROJECT_VERSION = \([0-9]*\);/\1/p' $project | head -1) + 1 ))
sed -i '' "s/CURRENT_PROJECT_VERSION = [0-9]*;/CURRENT_PROJECT_VERSION = $build;/" $project
archive="build/testflight/Squeaky-$version-$build.xcarchive"
echo "Squeaky $version, build $build"
xcodebuild -project Phone/Squeaky.xcodeproj -scheme SqueakyPhone -configuration Release \
  -destination "generic/platform=iOS" -archivePath "$archive" -allowProvisioningUpdates \
  DEVELOPMENT_TEAM=KMB36MW5KY CODE_SIGN_STYLE=Automatic PRODUCT_BUNDLE_IDENTIFIER=geotrac.squeaky \
  MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build" archive | grep -E "error:|ARCHIVE (SUCCEEDED|FAILED)"
if [[ -n "$ARCHIVE_ONLY" ]]; then exit 0; fi
export_options=build/testflight/ExportOptions.plist
cat > "$export_options" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>teamID</key><string>KMB36MW5KY</string>
<key>signingStyle</key><string>automatic</string>
<key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$export_options" \
  -exportPath build/testflight/export -allowProvisioningUpdates 2>&1 | grep -E "error|Upload|EXPORT (SUCCEEDED|FAILED)|uploaded"
