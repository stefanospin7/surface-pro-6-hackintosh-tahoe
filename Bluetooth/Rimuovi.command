#!/bin/bash
osascript -e 'do shell script "launchctl bootout system/local.surface.preferub500 || true; rm -f /Library/LaunchDaemons/local.surface.preferub500.plist /Library/PrivilegedHelperTools/local.surface.preferub500" with administrator privileges'
