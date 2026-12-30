#!/usr/bin/env bash
# Writes a fake version of the gitignored Firebase config, so the app can be built
# and tested without the real one.
set -euo pipefail

cat > android/app/google-services.json <<'JSON'
{
  "project_info": {
    "project_number": "123456789012",
    "project_id": "demo-pulsepages",
    "storage_bucket": "demo-pulsepages.appspot.com"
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
