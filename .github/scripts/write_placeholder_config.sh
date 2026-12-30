#!/usr/bin/env bash
# Writes fake versions of the gitignored config files, so the app can be built
# and tested without any real keys.
set -euo pipefail

mkdir -p lib/constants
cat > lib/constants/constants.dart <<'DART'
class Constants {
  static const String cloudinaryCloudName = 'placeholder';
  static const String cloudinaryUploadPreset = 'placeholder';
  static const String cloudinaryApiKey = 'placeholder';
  static const String cloudinaryApiSecret = 'placeholder';
  static const String chatApiKey = 'placeholder';
}
DART

cat > android/app/google-services.json <<'JSON'
{
  "project_info": {
    "project_number": "123456789012",
    "project_id": "pulsepages-placeholder",
    "storage_bucket": "pulsepages-placeholder.appspot.com"
  },
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "1:123456789012:android:0123456789abcdef",
        "android_client_info": { "package_name": "com.example.pulsepages" }
      },
      "oauth_client": [
        {
          "client_id": "123456789012-placeholder.apps.googleusercontent.com",
          "client_type": 3
        }
      ],
      "api_key": [{ "current_key": "placeholder" }],
      "services": {
        "appinvite_service": { "other_platform_oauth_client": [] }
      }
    }
  ],
  "configuration_version": "1"
}
JSON
