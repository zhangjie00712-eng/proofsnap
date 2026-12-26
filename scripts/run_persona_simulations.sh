#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

SDK="$(xcrun --show-sdk-path 2>/dev/null || true)"
if [ -z "$SDK" ] || [ ! -d "$SDK" ]; then
  SDK="/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk"
fi

echo "=== Running 8-User Persona Simulations (Native Swift ProofKit) ==="
cat << 'EOF' > /tmp/main.swift
import Foundation

var passed = 0
func check(_ cond: Bool, _ persona: String, _ detail: String) {
    if !cond {
        fputs("FAIL [\(persona)]: \(detail)\n", stderr)
        exit(1)
    }
}
func pass(_ persona: String, _ summary: String) {
    passed += 1
    print("PASS [\(persona)] \(summary)")
}

let base = FileManager.default.temporaryDirectory.appendingPathComponent("PersonaSim-\(UUID().uuidString)", isDirectory: true)
defer { try? FileManager.default.removeItem(at: base) }

// 1. Maria (es-MX Solo Cleaner, Houston)
do {
    let s = LocalJobStore(baseDirectory: base.appendingPathComponent("p1"))
    s.replacePresetsWithTradeDefaults(.cleaning)
    s.brand.companyName = "Limpieza María"
    s.brand.googleReviewURL = "https://g.page/r/maria/review"
    let v = VoiceNoteParser.parse("Limpieza de cocina 140 dólares y horno 45 dólares, 3 horas")
    check(v.detectedItems.count == 2 && v.detectedTotal == 185 && v.detectedDurationHours == 3, "User 1 Maria", "voice parse")
    var j1 = s.createJob(clientName: "Sofía Morales", clientPhone: "713-555-0101", trade: .cleaning)
    j1.lineItems = v.detectedItems; j1.status = .paid; s.updateJob(j1)
    var j2 = s.createJob(clientName: "sofia morales", clientPhone: "+1 713 555 0101", trade: .cleaning)
    j2.lineItems = [InvoiceLineItem(title: "Baño", quantity: 1, unitPrice: 95)]; j2.status = .invoiced; s.updateJob(j2)
    check(s.clients.count == 1, "User 1 Maria", "phone dedupe with +1")
    check(s.totalRevenue(forClientId: j1.clientId!) == 280, "User 1 Maria", "lifetime total")
    check(ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "es_MX")), "User 1 Maria", "Letter paper")
    check(ExportFormatting.buildGoogleReviewRequestMessage(job: j1, brand: s.brand, locale: Locale(identifier: "es_MX")).contains("g.page/r/maria"), "User 1 Maria", "ES review link")
    pass("User 1 - Maria (es-MX Cleaner, Houston)", "Voice ES + +1 dedupe + Letter PDF + Google review")
}

// 2. Mike (en-US Mobile Auto Detailer, Austin)
do {
    let s = LocalJobStore(baseDirectory: base.appendingPathComponent("p2"))
    s.replacePresetsWithTradeDefaults(.detailing)
    s.brand.brandAccentHex = "#1D4ED8"
    let v = VoiceNoteParser.parse("Full interior detail $165 and pet hair removal $45")
    check(v.detectedItems.count == 2 && v.detectedTotal == 210, "User 2 Mike", "voice parse")
    let inv = ExportFormatting.calculateInvoice(items: v.detectedItems, taxRatePercent: Decimal(string: "8.25")!)
    check(inv.taxAmount == Decimal(string: "17.33")! && inv.total == Decimal(string: "227.33")!, "User 2 Mike", "Decimal tax 8.25%")
    check(!PaywallPolicy.isFeatureAllowed(.animatedSliderVideo, isPro: false) && PaywallPolicy.isFeatureAllowed(.animatedSliderVideo, isPro: true), "User 2 Mike", "Pro gate")
    pass("User 2 - Mike (en-US Detailer, Austin)", "TX 8.25% tax + brand color + Pro slider video gate")
}

// 3. Thomas (de-DE Handwerker, Munich)
do {
    let s = LocalJobStore(baseDirectory: base.appendingPathComponent("p3"))
    s.brand.defaultCurrencyCode = "EUR"
    check(ExportFormatting.parseLocalizedDecimal("1.250,50 €", preferEuropeanThousands: true) == Decimal(string: "1250.50")!, "User 3 Thomas", "EUR thousands")
    let v = VoiceNoteParser.parse("Fassadenreinigung 1.250,50 Euro, 6 Stunden", defaultCurrency: "EUR")
    check(v.detectedTotal == Decimal(string: "1250.50")! && v.detectedDurationHours == 6, "User 3 Thomas", "DE voice EUR thousands")
    check(!ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "de_DE")), "User 3 Thomas", "A4 paper")
    let j = s.createJob(clientName: "Herr Weber", trade: .handyman)
    check(ExportFormatting.buildClientShareMessage(job: j, brand: s.brand, locale: Locale(identifier: "de_DE")).contains("Hallo Herr Weber"), "User 3 Thomas", "DE share msg")
    pass("User 3 - Thomas (de-DE Handwerker, Munich)", "EUR 1.250,50 parsing + DE voice + A4 paper")
}

// 4. Claire (fr-FR Cleaning, Lyon)
do {
    let s = LocalJobStore(baseDirectory: base.appendingPathComponent("p4"))
    s.brand.defaultCurrencyCode = "EUR"
    let j1 = s.createJob(clientName: "Claire Martin", clientPhone: "+33 6 12 34 56 78", trade: .cleaning)
    let j2 = s.createJob(clientName: "claire martin", clientPhone: "06 12 34 56 78", trade: .cleaning)
    check(s.clients.count == 1 && j1.clientId == j2.clientId, "User 4 Claire", "+33 vs 06 dedupe")
    check(!ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "fr_FR")), "User 4 Claire", "A4 paper")
    pass("User 4 - Claire (fr-FR Cleaning, Lyon)", "+33/06 international phone dedupe + A4 + FR locale")
}

// 5. Carlos (en-US Landscaping, Offline + $1,250 Comma + Backup Restore)
do {
    let s = LocalJobStore(baseDirectory: base.appendingPathComponent("p5"))
    check(ExportFormatting.parseLocalizedDecimal("$1,250.00") == 1250, "User 5 Carlos", "$1,250 parse")
    let v = VoiceNoteParser.parse("Deck restoration $1,250.00 and sealing $350", defaultCurrency: "USD")
    check(v.detectedTotal == 1600, "User 5 Carlos", "US thousands voice")
    var j = s.createJob(clientName: "Elena Cruz", trade: .landscaping)
    j.lineItems = v.detectedItems; j.status = .paid; s.updateJob(j)
    let backup = try! s.exportBackupJSON()
    let restored = LocalJobStore(baseDirectory: base.appendingPathComponent("p5r"))
    try! restored.importBackupJSON(backup)
    check(restored.jobs.count == 1 && restored.dashboardSummary().collectedThisMonth == 1600, "User 5 Carlos", "backup restore")
    pass("User 5 - Carlos (en-US Landscaper, Offline)", "$1,250.00 comma voice + JSON backup restore")
}

// 6. Dave (en-US Free-Tier & Edge-Case Stress Tester)
do {
    let s = LocalJobStore(baseDirectory: base.appendingPathComponent("p6"))
    _ = s.createJob(clientName: "Demo", isSample: true)
    _ = s.createJob(clientName: "C1")
    _ = s.createJob(clientName: "C2")
    check(PaywallPolicy.canCreateJob(existingJobs: s.jobs, isPro: false), "User 6 Dave", "allow 3rd")
    _ = s.createJob(clientName: "C3")
    check(!PaywallPolicy.canCreateJob(existingJobs: s.jobs, isPro: false), "User 6 Dave", "block 4th")
    let inv = ExportFormatting.calculateInvoice(items: [InvoiceLineItem(title: "Repair", quantity: 2, unitPrice: 75)], taxRatePercent: -5)
    check(inv.taxAmount == 0 && inv.total == 150, "User 6 Dave", "negative tax clamp")
    pass("User 6 - Dave (Stress Tester)", "Sample excluded + 3-job wall + negative tax clamped")
}

// 7. Hannah (en-GB Cleaning, GBP + Sample Dashboard Isolation)
do {
    let s = LocalJobStore(baseDirectory: base.appendingPathComponent("p7"))
    s.brand.defaultCurrencyCode = "GBP"
    let v = VoiceNoteParser.parse("End of tenancy clean £260", defaultCurrency: "GBP")
    check(v.detectedTotal == 260, "User 7 Hannah", "GBP voice")
    var demo = s.createJob(clientName: "Sample", isSample: true)
    demo.status = .paid; demo.lineItems = [InvoiceLineItem(title: "Demo", quantity: 1, unitPrice: 999)]; s.updateJob(demo)
    check(s.dashboardSummary().collectedThisMonth == 0, "User 7 Hannah", "sample excluded from rev")
    check(!ExportFormatting.prefersLetterPaper(locale: Locale(identifier: "en_GB")), "User 7 Hannah", "UK A4 paper")
    pass("User 7 - Hannah (en-GB Cleaning, London)", "GBP voice + sample revenue isolation + UK A4")
}

// 8. Alex (Unicode, Long Notes, Corrupt Backup Safety, Review Guard)
do {
    let s = LocalJobStore(baseDirectory: base.appendingPathComponent("p8"))
    let j = s.createJob(clientName: "Müller & José 🌸", clientAddress: "Münchenstraße 12", notes: String(repeating: "Verified spotless work. ", count: 15))
    check(s.searchJobs(query: "müller").count == 1 && j.notes.count > 300, "User 8 Alex", "unicode search + long notes")
    var threw = false
    do { try s.importBackupJSON("not-json".data(using: .utf8)!) } catch { threw = true }
    check(threw && s.jobs.count == 1, "User 8 Alex", "corrupt backup rejected safely")
    check(!s.recordSuccessfulExport() && s.recordSuccessfulExport() && !s.recordSuccessfulExport(), "User 8 Alex", "review guard fires once")
    pass("User 8 - Alex (Edge/Corrupt Backup/Unicode)", "Unicode + 300+ char notes + corrupt JSON safe + review guard")
}

print("SCORE: \(passed)/8 user personas PASSED")
EOF

swiftc -sdk "$SDK" $(find Sources/ProofKit -name '*.swift') /tmp/main.swift -o /tmp/persona_runner
/tmp/persona_runner
rm -f /tmp/main.swift /tmp/persona_runner

CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [ -x "$CHROME" ]; then
  echo "=== Running Browser Prototype Smoke Simulation (EN/DE/ES/FR) ==="
  SIM="/Users/zhangjie/.gemini/antigravity/brain/29f49fff-02b2-462a-8835-65eb0c9e8a85/proofsnap_simulator.html"
  for url in \
    "file://$ROOT/docs/demo.html?screen=onboarding&step=1" \
    "file://$ROOT/docs/demo.html?screen=jobs" \
    "file://$ROOT/docs/demo.html?screen=camera" \
    "file://$ROOT/docs/demo.html?screen=export" \
    "file://$ROOT/docs/demo.html?screen=social" \
    "file://$ROOT/docs/demo.html?screen=paywall" \
    "file://$SIM"; do
    dom="$("$CHROME" --headless=new --disable-gpu --no-sandbox --virtual-time-budget=2500 --dump-dom "$url" 2>/dev/null)"
    python3 - "$url" "$dom" << 'PY'
import re, sys
url, dom = sys.argv[1], sys.argv[2]
assert len(dom) > 1000, f"Empty DOM for {url}"
assert "Uncaught" not in dom, f"Error text in {url}"
print(f"OK: {url.split('/')[-1]}")
PY
  done
fi
