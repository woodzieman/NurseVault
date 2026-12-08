# NurseVault Agreement System Integration Guide

## Overview

This guide explains how to integrate the versioned agreement system into NurseVault to ensure:
- Users accept terms on first launch
- Re-prompting when terms are updated
- Audit trail for compliance
- Version control for future changes

## Architecture

```
NurseVaultCore (Shared Logic)
├── Agreement.swift
    ├── AgreementVersion (versioned terms model)
    ├── AgreementAcceptance (audit record)
    ├── AgreementStatus (current state)
    └── AgreementManager (business logic)

Sources/iOS/Agreement (UI Layer)
├── AgreementView.swift (first-launch gate)
├── AgreementSettingsView.swift (history & export)
└── AgreementReAcceptanceView.swift (update prompt)
```

## Integration Steps

### 1. Add AgreementManager to Your App Environment

**File: `Sources/iOS/NurseVaultApp.swift`** (or your main app entry point)

```swift
import SwiftUI
import NurseVaultCore

@main
struct NurseVaultApp: App {
    @StateObject private var agreementManager = AgreementManager()
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(agreementManager)
        }
    }
}
```

### 2. Gate RootView with Agreement Check

**File: `Sources/iOS/RootView.swift`**

```swift
import SwiftUI
import NurseVaultCore

struct RootView: View {
    @EnvironmentObject private var agreementManager: AgreementManager
    // ... your existing properties
    
    var body: some View {
        Group {
            if agreementManager.requiresAcceptance() {
                // Show agreement gate
                AgreementView()
                    .environmentObject(agreementManager)
            } else if agreementManager.checkForNewVersion() {
                // Show re-acceptance prompt
                AgreementReAcceptanceView()
                    .environmentObject(agreementManager)
            } else {
                // Show normal app content
                yourNormalContentView()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .agreementAccepted)) {
            _ in
            // React to acceptance (e.g., reload data)
        }
    }
    
    @ViewBuilder
    private func yourNormalContentView() -> some View {
        // Your existing RootView content
        NavigationSplitView {
            // Sidebar
        } detail: {
            // Detail
        }
    }
}
```

### 3. Add Agreement Settings to Your Settings View

**File: `Sources/iOS/Settings/VaultSettingsView.swift`**

```swift
import SwiftUI

struct VaultSettingsView: View {
    var body: some View {
        List {
            Section("Account") {
                // Your existing settings
            }
            
            Section("Compliance") {
                NavigationLink(destination: AgreementSettingsView()) {
                    Label("Agreement & Compliance", systemImage: "doc.text.badge.plus")
                }
            }
        }
    }
}
```

### 4. Handle Agreement Updates (App Store Release)

When you release a new version with updated terms:

**Option A: Hardcode New Version in AgreementManager**

Update `AgreementManager.loadCurrentAgreement()` to return the new version:

```swift
private static func loadCurrentAgreement() -> AgreementVersion {
    return AgreementVersion(
        version: "1.1.0",  // Bump version
        effectiveDate: Date(),
        summary: "Updated Professional Use Agreement with enhanced...",
        fullText: "..."
    )
}
```

**Option B: Remote Config (Recommended for Frequent Updates)**

Fetch agreement from a remote service:

```swift
private static func loadCurrentAgreement() async -> AgreementVersion {
    // Fetch from your API or Firebase Remote Config
    let url = URL(string: "https://api.nursevault.com/agreements/current")!
    let (data, _) = try? await URLSession.shared.data(from: url)
    return try? JSONDecoder().decode(AgreementVersion.self, from: data)
        ?? fallbackAgreement()
}
```

### 5. Testing the Agreement Flow

**Clear agreement state for testing:**

```swift
// In debug builds only
#if DEBUG
extension AgreementManager {
    func resetForTesting() {
        UserDefaults.standard.removeObject(forKey: "agreement.currentVersion")
        UserDefaults.standard.removeObject(forKey: "agreement.auditTrail")
        // Reinitialize
    }
}
#endif
```

**Simulate version update:**

```swift
// In debug menu or test code
agreementManager.updateToNewVersion(
    AgreementVersion(
        version: "2.0.0",
        summary: "Major update...",
        fullText: "..."
    )
)
```

## Compliance Features

### Audit Trail Export

Users (or compliance officers) can export the full audit trail as JSON:

```json
[
  {
    "id": "UUID",
    "agreementVersion": "1.0.0",
    "acceptedAt": "2026-12-07T10:30:00Z",
    "deviceIdentifier": "device-uuid",
    "appVersion": "5.6.0",
    "userConfirmedLicensedProfessional": true,
    "userConfirmedPhysicianDirection": true
  }
]
```

### Re-Acceptance Logic

The system automatically triggers re-acceptance when:
- User has never accepted any version
- Current version > last accepted version
- You call `updateToNewVersion()` with a newer version

### Notification System

React to agreement events:

```swift
.onReceive(NotificationCenter.default.publisher(for: .agreementAccepted)) {
    notification in
    let version = notification.userInfo?["version"] as? String
    // Update UI, unlock features, etc.
}

.onReceive(NotificationCenter.default.publisher(for: .agreementReAcceptanceRequired)) {
    notification in
    let oldVersion = notification.userInfo?["oldVersion"] as? String
    let newVersion = notification.userInfo?["newVersion"] as? String
    // Show update prompt
}
```

## Best Practices

### 1. Conspicuous Acceptance

- Use explicit "I Agree" button (not just "OK" or "Continue")
- Make confirmations mandatory (toggles start unchecked)
- Show version number and effective date prominently

### 2. Audit Trail Integrity

- **Never allow users to delete audit records** (append-only)
- Consider signing audit records with a server-side key for legal defensibility
- Store copies server-side if possible (not just UserDefaults)

### 3. Privacy Considerations

- Device identifier should be privacy-preserving (not IMEI/UDID)
- Allow users to export their data (GDPR/CCPA compliance)
- Don't collect unnecessary PII in audit trail

### 4. Offline-First

- Current implementation uses UserDefaults (works offline)
- Sync audit trail to server when connectivity is available (optional)
- Handle version mismatches gracefully

### 5. Legal Review

Before shipping:
- ✅ Have attorney review agreement text
- ✅ Verify HAI-DEF flow-down clause matches Google's current terms
- ✅ Check state-specific licensing board requirements
- ✅ Confirm FDA non-device classification still holds

## File Locations

```
Packages/NurseVaultCore/Sources/NurseVaultCore/
└── Agreement.swift                    # Core logic

Sources/iOS/Agreement/
├── AgreementView.swift               # First-launch gate
├── AgreementSettingsView.swift       # History & export
└── INTEGRATION_GUIDE.md              # This file
```

## Next Steps

1. **Wire into RootView** — Add the agreement gate logic
2. **Add to Settings** — Link from settings screen
3. **Test the flow** — Verify first-launch and re-acceptance work
4. **Legal review** — Have agreement text reviewed by attorney
5. **Server sync** (optional) — Add backend audit trail storage
6. **Remote config** (optional) — Enable dynamic agreement updates

## Support

For questions or issues:
- Check the main README.md for app architecture
- Review CODE_AUDIT.md for security considerations
- Contact: [your contact info]
