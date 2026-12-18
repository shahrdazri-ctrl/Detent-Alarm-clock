# DETENT 1.0.0 · Release checklist

The time ranges are planning estimates. Allow extra time for account approval, a full wake-check cycle, device testing and App Review. Use the green main commit and download its detent-ci-results artifact.

## Minutes 0–3 · Identity and signing

- In project.yml set DEVELOPMENT_TEAM to your Apple team ID. Check APP_BUNDLE_ID_PREFIX (com.detentapp), APP_GROUP_ID (group.com.detentapp.detent) and ICLOUD_CONTAINER_ID (iCloud.com.detentapp.detent). Match bundleIDPrefix, appGroupID and iCloudContainerID in Shared/AppConstants.swift. Keep product IDs aligned with Config/Detent.storekit and App Store Connect.
- Run xcodegen generate and open DETENT.xcodeproj in Xcode 26.1+. Select the DETENT scheme and verify automatic signing for app and extension. CI simulator signing is separate.

## Minutes 3–6 · Capabilities and purchases

- Register com.detentapp.detent and com.detentapp.detent.widgets. Enable the shared App Group on both. Enable iCloud CloudKit and push notifications on the app. Confirm the private container, sync across two devices and deploy the development schema to production.
- Complete agreements, banking and tax details. Create DETENT Pro subscription group with com.detentapp.detent.pro.annual ($39.99 per year, one-week free introductory trial) and com.detentapp.detent.pro.monthly ($5.99 per month). Create com.detentapp.detent.pro.lifetime as a separate $59.99 non-consumable. Supply localizations and review images.

## Minutes 6–9 · Public pages

- Replace support@detentapp.com with a monitored address in both HTML files. Confirm the effective date. Publish AppStore/web as a GitHub Pages artifact or copy it to the configured Pages source. Test both HTTPS pages in a signed-out browser.
- Replace detentapp.com links in PaywallView.swift and SettingsView.swift with the verified privacy.html and support.html URLs. Paste those URLs into App Store Connect. Regenerate and rerun tests after edits.
- Check every marketing claim against device results. Remove absolute battery claims before publication unless substantiated. Review the Braun keyword for trademark compliance. Confirm the age questionnaire and privacy answers against the signed binary.

## Minutes 9–12 · Signed iPhone checks

- On iOS 26.1+ test all four chassis, icon switching, feedback toggles, faders, fade-out, landscape dimming and idle timer restoration. Confirm widgets and Control Center share the correct slot.
- Enable alarms, set Silent and Sleep Focus, choose Test Real Alarm in 10 Seconds and lock the phone. Verify the alert, Disarm action, system stop, hardware buttons and foreground audio separately. Test each ritual, the emergency bolt and the denied-permission recovery.
- Use a scheduled Pro alarm with Wake Check. Confirm after five minutes and verify cancellation. Repeat without confirming and check the backup at 6m30s. Confirm the wake log and streak.
- Disable local StoreKit configuration for sandbox device testing. Purchase an eligible annual trial, restore on another installation, and verify cancellation and refund handling.

## Minutes 12–15 · Submission

- Select Any iOS Device, then Product → Archive → Distribute App → App Store Connect. Validate and upload. Check the archive excludes Detent.storekit and contains all six CAFs.
- Select the processed build, paste AppStore/METADATA.md fields, upload the six 1320×2868 PNGs from AppStore/Screenshots in the Actions artifact, attach the three purchases to version 1.0.0, and add review contact details. Check export compliance and release timing.
- Apply to the Apple Small Business Program if eligible for the 15% commission rate. Submit for Review after all checks pass.
