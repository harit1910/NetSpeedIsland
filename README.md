# NetSpeedIsland (iOS Dynamic Island — Free Install from Windows)

A native **SwiftUI + ActivityKit** iOS app that displays real-time upload and download speeds in the **Dynamic Island** and on the **Lock Screen**—designed to be compiled for free on **GitHub Actions** (no Mac needed) and installed on your iPhone using a **free Apple ID** via **Sideloadly**.

## What it does
- Reads real Wi-Fi (`en*`) and Cellular (`pdp_ip*`) byte counters from iOS using `getifaddrs` (handles 32-bit counter wraparound).
- Shows live `↓ Download` and `↑ Upload` speeds in:
  - **Compact Dynamic Island** (flanking the camera cutout)
  - **Expanded Dynamic Island** (live values, connection type, peak speeds, session total)
  - **Minimal Bubble** (when another Live Activity is active)
  - **Lock Screen Live Activity** banner
- Supports **Auto (`B/s` / `KB/s` / `MB/s` / `GB/s`)**, **Mbps**, and **MB/s** units.
- Includes a **Speed Burst** test button inside the app so you can immediately verify live throughput updates.
- **No App Groups required** — `ActivityKit` passes updates directly from the app to the widget extension, making free Apple ID sideloading painless.

---

## How to Build & Install for Free (Windows PC, No Mac)

### Step 1: Upload this project to GitHub (free)
1. Create a free account at [github.com](https://github.com) if you don't have one.
2. Click **New repository**, name it `NetSpeedIsland`, set it to **Public** (free unlimited macOS build minutes), and click **Create repository**.
3. Upload **all files inside the `NetSpeedIsland` folder**—including the hidden `.github/workflows/build-ipa.yml` file!
   - Easiest way from Windows: install **Git** or **GitHub Desktop**, clone your new repo, copy everything from `NetSpeedIsland/` into it, commit, and push to `main`.
   - *(If you use the GitHub website uploader directly, note that drag-and-drop sometimes skips hidden folders like `.github`; if so, create `.github/workflows/build-ipa.yml` via **Add file → Create new file** and paste its contents.)*

### Step 2: Download your compiled `.ipa`
1. Open the **Actions** tab in your GitHub repository.
2. Click the **Build Unsigned iOS IPA** workflow run (it starts automatically on push to `main`, or click **Run workflow** manually).
3. Wait ~2–4 minutes until it turns green.
4. Scroll to **Artifacts** at the bottom and download **`NetSpeedIsland-unsigned-ipa`**, then unzip it to get **`NetSpeedIsland.ipa`**.

### Step 3: Install onto your iPhone with Sideloadly (free Apple ID)
1. On Windows, install:
   - **iTunes** (the non-Microsoft Store desktop version from Apple's website) so Windows has Apple USB drivers.
   - **Sideloadly** from [sideloadly.io](https://sideloadly.io).
2. Connect your iPhone to your Windows PC with a USB cable and tap **Trust** on your iPhone.
3. Open **Sideloadly**:
   - Drag **`NetSpeedIsland.ipa`** into Sideloadly.
   - Enter your **free Apple ID** (no \$99 developer account needed).
   - Click **Start** (enter your Apple ID password / 2FA code when prompted).
4. On your iPhone:
   - Go to **Settings → General → VPN & Device Management** → tap your Apple ID → **Trust**.
   - Turn on **Developer Mode** in **Settings → Privacy & Security → Developer Mode** (restart when prompted).
5. Open **NetSpeed**, allow **Live Activities**, and tap **Start Dynamic Island**.

> **Free Apple ID limit:** Apps signed with a free Apple ID work for **7 days**. Just re-install with Sideloadly once a week (or enable Sideloadly's Wi-Fi auto-refresh).

---

## Important iOS Limits to Know
- **Requires:** iPhone 14 Pro or newer (Dynamic Island) running **iOS 16.2+**.
- **Background updates:** Apple suspends standard background app timers shortly after you leave an app (usually within 15–30 seconds). When **NetSpeed** is in the foreground (or briefly after switching apps), speeds update every second.
- **No paid Apple Developer account needed:** However, because there is no push notification server, reopening **NetSpeed** resumes live 1-second updates.

## Project Structure
```text
NetSpeedIsland/
├── .github/workflows/build-ipa.yml   # Free macOS cloud build -> unsigned .ipa
├── project.yml                       # XcodeGen configuration
├── Shared/
│   └── NetSpeedAttributes.swift      # Shared ActivityKit model & unit formatter
├── App/
│   ├── Info.plist                    # Enables NSSupportsLiveActivities
│   ├── NetSpeedIslandApp.swift       # SwiftUI @main entry point
│   ├── NetworkSpeedMonitor.swift     # Real getifaddrs byte polling + Live Activity updates
│   ├── ContentView.swift             # Main app UI & burst test button
│   └── Assets.xcassets/              # 1024x1024 AppIcon & AccentColor
└── Widget/
    ├── Info.plist                    # WidgetKit extension Info.plist
    ├── NetSpeedWidgetBundle.swift    # WidgetBundle @main entry point
    └── NetSpeedLiveActivity.swift    # Dynamic Island + Lock Screen views
```
