# App Store Connect — App Review Information Notes

Copy-paste the block below into **App Store Connect → App Review Information → Notes** when submitting SnapAfter `1.0.0`.

---

```text
Hello App Review Team,

SnapAfter is a 100% offline-first Before & After job photo documentation tool for solo field-service professionals (cleaners, mobile car detailers, landscapers, handymen).

No account or login is required — all jobs, client contacts, photos, signatures, and invoice records remain strictly on the user's device.

Quick walkthrough to test every feature:
1. On first launch, tap "Try Sample Job" to load a built-in two-area sample job (Kitchen & Oven + SUV Driver Cabin) with sample Before/After photos and sample invoice line items. The sample job does NOT count against the user's 3 free real jobs.
2. Tap any photo slot to open the Ghost Overlay Camera (supports live camera capture on physical devices, photo library import, and clean fallback on environments without a camera). Tap "Mark up" below any photo to draw circles/arrows.
3. Tap "Export Report / Social" at the bottom:
   - PDF & Invoice tab: generates a clean, ad-free PDF report with optional itemized invoice, payment instructions, and finger signature capture.
   - Social Post tab: generates 4:5 or 9:16 Before/After collages (free) and 5-second H.264 MP4 slider videos (SnapAfter Pro).
4. In-App Purchases (StoreKit 2):
   - io.github.zhangjie00712.snapafter.pro.annual ($39.99/yr, 7-day free trial)
   - io.github.zhangjie00712.snapafter.pro.monthly ($6.99/mo)
   - io.github.zhangjie00712.snapafter.pro.lifetime ($69.99 one-time)
   Full subscription auto-renewal terms, Restore Purchases, Terms of Use (Apple Standard EULA), and Privacy Policy links are visible directly inside the Paywall and in Settings → Support & Legal.

Permissions are all optional and requested only on use:
- Camera: snap Before/After job photos
- Photo Library: import photos / choose business logo / save exported social images & videos
- Location (When In Use): optionally stamp GPS/street address onto job photos
- Microphone & Speech Recognition: optionally dictate job notes/invoice items (on-device recognition preferred)

Thank you!
```

## Checklist Before Clicking "Submit for Review"
- [x] Replace `YOUR_GITHUB_USERNAME` in `ProofSnapApp/App/DesignSystem.swift` (`AppLinks.websiteBase`) with `https://zhangjie00712-eng.github.io/proofsnap`.
- [ ] Fill **App Privacy** nutrition label in App Store Connect as **"Data Not Collected"** (matches `PrivacyInfo.xcprivacy`).
- [ ] Attach all 3 IAP products (`annual`, `monthly`, `lifetime`) to the `1.0.0` version submission page so Apple reviews them together with the binary.
- [ ] Confirm **Export Compliance** = **No** (SnapAfter uses no custom/non-exempt encryption).
- [ ] Confirm **Age Rating** = **4+**.
- [x] Bundle ID `io.github.zhangjie00712.snapafter` and iPhone-only (`TARGETED_DEVICE_FAMILY = 1`).
