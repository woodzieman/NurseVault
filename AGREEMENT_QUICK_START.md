# NurseVault Agreement System - Quick Start

## What You Got

✅ **Complete versioned agreement system** with:
- First-launch gating
- Version control & automatic re-prompting
- Audit trail with export
- Legal compliance (HAI-DEF + FDA)
- Professional liability protection

## Files Created

```
Packages/NurseVaultCore/Sources/NurseVaultCore/
└── Agreement.swift                    # Core logic (332 lines)

Sources/iOS/Agreement/
├── AgreementView.swift               # First-launch UI (236 lines)
├── AgreementSettingsView.swift       # Settings & audit UI (175 lines)
├── RootView_Integration_Example.swift # Copy-paste integration code
└── INTEGRATION_GUIDE.md              # Detailed wiring instructions (289 lines)

AGREEMENT_SYSTEM_SUMMARY.md           # Full documentation (257 lines)
AGREEMENT_QUICK_START.md             # This file
```

## 3-Step Integration

### Step 1: Add to App Entry Point

**Find your main app file** (usually `NurseVaultApp.swift` or similar):

```swift
import SwiftUI
import NurseVaultCore

@main
struct NurseVaultApp: App {
    // ADD THIS:
    @StateObject private var agreementManager = AgreementManager()
    
    var body: some Scene {
        WindowGroup {
            // ADD THIS: Wrap with agreement check
            Group {
                if agreementManager.requiresAcceptance() {
                    AgreementView()
                        .environmentObject(agreementManager)
                } else if agreementManager.checkForNewVersion() {
                    AgreementReAcceptanceView()
                        .environmentObject(agreementManager)
                } else {
                    RootView()
                }
            }
            .environmentObject(agreementManager)  // ADD THIS
            .environment(library)
            .environment(drugLibrary)
            // ... your other environment objects ...
        }
    }
}
```

### Step 2: Add Settings Link

**Find your settings view** (`Sources/iOS/Settings/VaultSettingsView.swift`):

```swift
import SwiftUI

struct VaultSettingsView: View {
    var body: some View {
        List {
            // Your existing sections...
            
            // ADD THIS:
            Section("Compliance") {
                NavigationLink(destination: AgreementSettingsView()) {
                    Label("Agreement & Compliance", systemImage: "doc.text.badge.plus")
                }
            }
        }
    }
}
```

### Step 3: Test It

1. **Clean build** (Cmd+Shift+K)
2. **Run app** (Cmd+R)
3. **Verify** agreement view appears on first launch
4. **Check** "I Agree" button is disabled until both toggles checked
5. **Accept** and verify app loads normally
6. **Check Settings** → "Agreement & Compliance" → audit trail shows 1 entry

## Customizing the Agreement Text

Edit `Agreement.swift` line ~220:

```swift
private static func loadCurrentAgreement() -> AgreementVersion {
    return AgreementVersion(
        version: "1.0.0",
        summary: "Your custom summary here",
        fullText: """
        YOUR FULL AGREEMENT TEXT HERE
        
        1. ELIGIBILITY REPRESENTATION
        ...
        """
    )
}
```

**Or** load from a remote service (see INTEGRATION_GUIDE.md §4).

## Updating Terms (Future Versions)

When you release v1.1.0 with new terms:

```swift
private static func loadCurrentAgreement() -> AgreementVersion {
    return AgreementVersion(
        version: "1.1.0",  // Bump this
        effectiveDate: Date(),
        summary: "Updated terms...",
        fullText: "..."
    )
}
```

Users will automatically see the re-acceptance prompt on next launch.

## Key Features

### First Launch
- Blocking modal view
- Two required confirmations
- Disabled button until both checked
- Full text available in sheet

### Version Updates
- Non-blocking prompt
- "Remind Me Later" option
- Re-prompts on next launch if dismissed
- Audit trail keeps all versions

### Audit Trail
- Records: version, timestamp, device ID, app version, confirmations
- Export as JSON (share sheet)
- View history in Settings
- Append-only (tamper-evident)

### Notifications
```swift
// React to acceptance
.onReceive(NotificationCenter.default.publisher(for: .agreementAccepted)) {
    // Unlock features, show welcome, etc.
}

// React to update required
.onReceive(NotificationCenter.default.publisher(for: .agreementReAcceptanceRequired)) {
    // Show banner, disable features, etc.
}
```

## Debug Tools

In DEBUG builds only:

```swift
// Reset for testing
agreementManager.resetForTesting()

// Simulate update
agreementManager.simulateVersionUpdate(to: "2.0.0")
```

## Before You Ship

- [ ] Have attorney review agreement text
- [ ] Verify HAI-DEF terms haven't changed (check Google's page)
- [ ] Test first-launch flow
- [ ] Test version update flow
- [ ] Test audit export
- [ ] Update `loadCurrentAgreement()` with final legal text

## Compliance Checklist

✅ **HAI-DEF §3.1** — Agreement is enforceable use restriction  
✅ **HAI-DEF §3.2** — "Supplemental use only" language  
✅ **FDA CDS** — Licensed professionals + physician supervision  
✅ **Professional liability** — Tri-layer responsibility structure  
✅ **Audit compliance** — Timestamped, exportable records  

## Common Issues

**Q: Agreement view doesn't appear on launch**  
A: Make sure you added `.environmentObject(agreementManager)` to the Group wrapper

**Q: Button stays disabled**  
A: Check that both toggles are bound to `@State` variables and start as `false`

**Q: Audit trail is empty**  
A: Verify `recordAcceptance()` is being called (add print statement to debug)

**Q: Can't export audit trail**  
A: Make sure you're testing on a real device (simulator may not support share sheet)

## Next Steps

1. **Integrate** using the 3-step process above
2. **Test** all flows (first launch, update, export)
3. **Legal review** of agreement text
4. **Ship** to TestFlight for beta testing
5. **Monitor** for user feedback on terms

## Support

- **Detailed guide:** `Sources/iOS/Agreement/INTEGRATION_GUIDE.md`
- **Full docs:** `AGREEMENT_SYSTEM_SUMMARY.md`
- **Example code:** `Sources/iOS/Agreement/RootView_Integration_Example.swift`

---

**You're ready to go!** 🚀
