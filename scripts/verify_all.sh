#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "=== 1. Swift typecheck (Sources/ProofKit) ==="
SDK="$(xcrun --show-sdk-path 2>/dev/null || true)"
if [ -z "$SDK" ] || [ ! -d "$SDK" ]; then
  SDK="/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk"
fi
swiftc -typecheck -sdk "$SDK" $(find Sources/ProofKit -name '*.swift')
echo "OK: ProofKit typecheck passed"

echo "=== 2. Swift parse (ProofSnapApp + Tests) ==="
find ProofSnapApp Tests -name '*.swift' -print0 | xargs -0 swiftc -parse
echo "OK: ProofSnapApp & Tests syntax passed"

echo "=== 3. ProofKit runtime assertion suite ==="
cat << 'EOF' > /tmp/main.swift
import Foundation

func expect(_ condition: Bool, _ msg: String, line: Int = #line) {
    if !condition {
        fputs("FAIL (line \(line)): \(msg)\n", stderr)
        exit(1)
    }
}

let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("ProofSnapVerify-\(UUID().uuidString)", isDirectory: true)
defer { try? FileManager.default.removeItem(at: tempDir) }

let fixedDate = ISO8601DateFormatter().date(from: "2026-06-15T10:00:00Z")!
let store = LocalJobStore(baseDirectory: tempDir)
let j1 = store.createJob(clientName: "Sarah Miller", clientPhone: "(555) 123-4567", clientAddress: "123 Oak St", trade: .cleaning, initialAreaTitle: "Kitchen", createdAt: fixedDate)
let j2 = store.createJob(clientName: " sarah miller ", clientPhone: "5551234567", clientEmail: "sarah@example.com", trade: .cleaning, createdAt: fixedDate)
expect(j1.reportNumber == "PS-2026-0001", "reportNumber 1")
expect(j2.reportNumber == "PS-2026-0002", "reportNumber 2")
expect(store.clients.count == 1, "client dedupe")
expect(j1.clientId == j2.clientId, "linked clientId")
try! store.save()

let reloaded = LocalJobStore(baseDirectory: tempDir)
try! reloaded.load()
expect(reloaded.jobs.count == 2 && reloaded.nextReportSequence == 3, "reload")

let sample = Job(reportNumber: "PS-DEMO-0001", clientName: "Sample", isSample: true)
expect(PaywallPolicy.canCreateJob(existingJobs: [sample, j1, j2], isPro: false), "3rd free allowed")
expect(!PaywallPolicy.canCreateJob(existingJobs: [sample, j1, j2, Job(reportNumber: "PS-2026-0003", clientName: "Third")], isPro: false), "4th blocked")
expect(!PaywallPolicy.stampsAppAdWatermarkOnFreePDF, "no spam watermark")

let en = VoiceNoteParser.parse("Deep cleaned kitchen and oven for Sarah, 2.5 hours, total $180")
expect(en.detectedDurationHours == Decimal(string: "2.5") && en.detectedTotal == Decimal(180) && en.detectedItems.count == 1, "EN voice")
let de = VoiceNoteParser.parse("Küche gründlich gereinigt, 2 Stunden, 180 Euro", defaultCurrency: "EUR")
expect(de.detectedDurationHours == Decimal(2) && de.detectedTotal == Decimal(180), "DE voice")
let es = VoiceNoteParser.parse("Lavado de alfombra 85 dólares y limpieza de patio 60 dólares, 3 horas")
expect(es.detectedItems.count == 2 && es.detectedTotal == Decimal(145), "ES voice")
let fr = VoiceNoteParser.parse("Nettoyage complet du salon, 2 heures, 140 euros", defaultCurrency: "EUR")
expect(fr.detectedDurationHours == Decimal(2) && fr.detectedTotal == Decimal(140), "FR voice")

let items = [
    InvoiceLineItem(title: "Deep Clean", quantity: Decimal(string: "1.5")!, unitPrice: Decimal(string: "33.33")!),
    InvoiceLineItem(title: "Oven", quantity: 1, unitPrice: Decimal(string: "45.10")!)
]
let inv = ExportFormatting.calculateInvoice(items: items, taxRatePercent: Decimal(string: "8.25")!)
expect(inv.subtotal == Decimal(string: "95.10")! && inv.taxAmount == Decimal(string: "7.85")! && inv.total == Decimal(string: "102.95")!, "invoice math")
expect(ExportFormatting.formatCoordinates(lat: 37.774929, lon: -122.419416) == "37.77493, -122.41942", "coords")

// Dashboard, presets, review trigger, Google review message & v1 backwards-compat
let dStore = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("dash", isDirectory: true))
dStore.replacePresetsWithTradeDefaults(.detailing)
expect(!dStore.servicePresets.isEmpty && dStore.brand.defaultTrade == .detailing, "presets seed")
var dSample = dStore.createJob(clientName: "Demo", isSample: true, createdAt: fixedDate)
dSample.status = .paid
dSample.lineItems = [InvoiceLineItem(title: "Demo", quantity: 1, unitPrice: Decimal(999))]
dStore.updateJob(dSample)
var dPaid = dStore.createJob(clientName: "Alice", trade: .detailing, createdAt: fixedDate)
dPaid.status = .paid
dPaid.lineItems = [InvoiceLineItem(title: "Detail", quantity: 1, unitPrice: Decimal(220))]
dStore.updateJob(dPaid)
var dUnpaid = dStore.createJob(clientName: "Bob", trade: .detailing, createdAt: fixedDate)
dUnpaid.status = .invoiced
dUnpaid.lineItems = [InvoiceLineItem(title: "Wash", quantity: 1, unitPrice: Decimal(95))]
dStore.updateJob(dUnpaid)
let dash = dStore.dashboardSummary(referenceDate: Date())
expect(dash.collectedThisMonth == Decimal(220) && dash.pendingBalance == Decimal(95) && dash.completedJobsCount == 2 && dash.unpaidJobsCount == 1, "dashboard math")
expect(!dStore.recordSuccessfulExport() && dStore.recordSuccessfulExport() && !dStore.recordSuccessfulExport(), "review trigger fires once on #2")

let rBrand = BrandProfile(companyName: "Shine Pros", googleReviewURL: "https://g.page/r/shine/review")
expect(ExportFormatting.buildGoogleReviewRequestMessage(job: dPaid, brand: rBrand, locale: Locale(identifier: "en_US")).contains("https://g.page/r/shine/review"), "EN review msg")
expect(ExportFormatting.buildGoogleReviewRequestMessage(job: dPaid, brand: rBrand, locale: Locale(identifier: "de_DE")).contains("Google-Bewertung"), "DE review msg")
expect(ExportFormatting.buildGoogleReviewRequestMessage(job: dPaid, brand: rBrand, locale: Locale(identifier: "es_MX")).contains("reseña"), "ES review msg")
expect(ExportFormatting.buildGoogleReviewRequestMessage(job: dPaid, brand: rBrand, locale: Locale(identifier: "fr_FR")).contains("avis Google"), "FR review msg")

let v1Dir = tempDir.appendingPathComponent("v1", isDirectory: true)
try! FileManager.default.createDirectory(at: v1Dir, withIntermediateDirectories: true)
try! """
{"jobs":[],"clients":[],"brand":{"companyName":"Old Co","phone":"555","email":"","socialHandle":"","paymentInstructions":"","defaultCurrencyCode":"USD","defaultTaxRatePercent":0},"watermarkConfig":{"showTimestamp":true,"showLocation":true,"showBeforeAfterBadge":true,"dateFormatStyle":"yyyy-MM-dd","use24HourClock":true},"nextReportSequence":5,"schemaVersion":1}
""".data(using: .utf8)!.write(to: v1Dir.appendingPathComponent("store.json"))
let legacy = LocalJobStore(baseDirectory: v1Dir)
try! legacy.load()
expect(legacy.brand.companyName == "Old Co" && !legacy.hasCompletedOnboarding && !legacy.servicePresets.isEmpty && legacy.brand.brandAccentHex == "#EA580C", "v1 decode compat")

dStore.brand.brandAccentHex = "#1D4ED8"
let backupData = try! dStore.exportBackupJSON()
let restored = LocalJobStore(baseDirectory: tempDir.appendingPathComponent("restored", isDirectory: true))
try! restored.importBackupJSON(backupData)
expect(restored.brand.brandAccentHex == "#1D4ED8" && restored.jobs.count == dStore.jobs.count, "backup roundtrip")
if let cid = dPaid.clientId {
    expect(restored.totalRevenue(forClientId: cid) == Decimal(220), "client lifetime revenue")
}

// Payment reminder, CSV export (BOM + formula guard + sample exclusion) & repeat-visit duplicate
let remBrand = BrandProfile(companyName: "Shine Co", paymentInstructions: "Zelle: 555-0199")
let remEN = ExportFormatting.buildPaymentReminderMessage(job: dUnpaid, brand: remBrand, locale: Locale(identifier: "en_US"))
let remDE = ExportFormatting.buildPaymentReminderMessage(job: dUnpaid, brand: remBrand, locale: Locale(identifier: "de_DE"))
let remES = ExportFormatting.buildPaymentReminderMessage(job: dUnpaid, brand: remBrand, locale: Locale(identifier: "es_MX"))
let remFR = ExportFormatting.buildPaymentReminderMessage(job: dUnpaid, brand: remBrand, locale: Locale(identifier: "fr_FR"))
expect(remEN.contains("95.00") && remEN.contains("Zelle: 555-0199"), "EN payment reminder")
expect(remDE.contains("Erinnerung"), "DE payment reminder")
expect(remES.contains("recordatorio"), "ES payment reminder")
expect(remFR.contains("rappel"), "FR payment reminder")

var csvSource = dStore.createJob(clientName: "=SUM(A1), \"VIP\"", clientAddress: "123 Oak, TX", trade: .cleaning, createdAt: fixedDate)
csvSource.lineItems = [InvoiceLineItem(title: "Clean", quantity: 1, unitPrice: Decimal(200))]
csvSource.taxRatePercent = Decimal(10)
csvSource.status = .paid
csvSource.signedByName = "Sofía"
csvSource.photoPairs = [PhotoPair(areaTitle: "Kitchen", note: "Old", before: CapturedPhotoMeta(filename: "b.jpg"), after: CapturedPhotoMeta(filename: "a.jpg"))]
dStore.updateJob(csvSource)
let csvData = ExportFormatting.generateJobsCSV(jobs: dStore.jobs)
let csvText = String(data: csvData, encoding: .utf8)!
expect(Array(csvData.prefix(3)) == [0xEF, 0xBB, 0xBF] && csvText.contains("Report #,Date,Client"), "CSV BOM header")
expect(!csvText.contains("PS-DEMO-0001"), "CSV excludes sample")
expect(csvText.contains("\"'=SUM(A1), \"\"VIP\"\"\"") && csvText.contains("200.00,10.00,20.00,220.00"), "CSV formula guard & math")

let rebooked = dStore.duplicateJobForRepeatVisit(from: csvSource, createdAt: Date())
expect(rebooked.id != csvSource.id && rebooked.clientId == csvSource.clientId, "rebook identity")
expect(rebooked.status == .inProgress && rebooked.clientSignatureFilename == nil, "rebook reset status/sig")
expect(rebooked.photoPairs.count == 1 && rebooked.photoPairs[0].areaTitle == "Kitchen" && rebooked.photoPairs[0].before == nil && rebooked.photoPairs[0].note.isEmpty, "rebook resets photos")
expect(rebooked.lineItems.count == 1 && rebooked.lineItems[0].id != csvSource.lineItems[0].id && rebooked.lineItems[0].unitPrice == Decimal(200), "rebook clones items")
var missJob = Job(reportNumber: "PS-2026-0088", clientName: "MissCheck")
missJob.photoPairs = [
    PhotoPair(areaTitle: "A", before: CapturedPhotoMeta(filename: "b1.jpg"), after: nil),
    PhotoPair(areaTitle: "B", before: CapturedPhotoMeta(filename: "b2.jpg"), after: CapturedPhotoMeta(filename: "a2.jpg")),
    PhotoPair(areaTitle: "C", before: nil, after: nil)
]
expect(missJob.missingAfterCount == 1 && missJob.completedPairCount == 1, "missingAfterCount")

print("OK: ProofKit runtime assertions passed")
EOF
swiftc -sdk "$SDK" $(find Sources/ProofKit -name '*.swift') /tmp/main.swift -o /tmp/proofsnap_verify_runner
/tmp/proofsnap_verify_runner
rm -f /tmp/main.swift /tmp/proofsnap_verify_runner

echo "=== 4. plutil lint ==="
plutil -lint \
  ProofSnap.xcodeproj/project.pbxproj \
  ProofSnapApp/Resources/Info.plist \
  ProofSnapApp/Resources/PrivacyInfo.xcprivacy \
  ProofSnapApp/Resources/*.lproj/Localizable.strings \
  ProofSnapApp/Resources/*.lproj/InfoPlist.strings

echo "=== 5. JSON validation ==="
for jf in ProofSnapApp/Resources/ProofSnap.storekit $(find ProofSnapApp/Resources/Assets.xcassets -name 'Contents.json'); do
  python3 -m json.tool "$jf" > /dev/null
done
echo "OK: All JSON files valid"

echo "=== 6. Localization parity, pbxproj coverage & iOS 16 compat ==="
python3 - << 'PY'
import pathlib, plistlib, re, subprocess

root = pathlib.Path(".")
pbx = (root / "ProofSnap.xcodeproj/project.pbxproj").read_text()
swift_files = sorted(list((root / "Sources/ProofKit").rglob("*.swift")) + list((root / "ProofSnapApp").rglob("*.swift")))
missing = [f.as_posix() for f in swift_files if f.as_posix() not in pbx]
assert not missing, f"Missing Swift files in pbxproj: {missing}"
assert "PrivacyInfo.xcprivacy" in pbx, "PrivacyInfo.xcprivacy missing from pbxproj"
assert "InfoPlist.strings" in pbx, "InfoPlist.strings missing from pbxproj"
print(f"OK: pbxproj covers all {len(swift_files)} Swift files + PrivacyInfo + InfoPlist.strings")

langs = ["en", "de", "es", "fr"]
for name in ["Localizable.strings", "InfoPlist.strings"]:
    tables = {}
    for lang in langs:
        p = root / f"ProofSnapApp/Resources/{lang}.lproj/{name}"
        xml = subprocess.check_output(["plutil", "-convert", "xml1", "-o", "-", str(p)])
        tables[lang] = plistlib.loads(xml)
    en_keys = set(tables["en"].keys())
    spec_re = re.compile(r"%(?:\d+\$)?[@dDuUxXfFeEgGcCsSp]|%lld|%ld|%llu")
    for lang in langs:
        t = tables[lang]
        assert set(t.keys()) == en_keys, f"{name} [{lang}] key mismatch"
        for k, v in t.items():
            assert v.strip(), f"{name} [{lang}] empty value for {k}"
            assert sorted(spec_re.findall(v)) == sorted(spec_re.findall(tables["en"][k])), f"{name} [{lang}] specifier mismatch for {k}"
    print(f"OK: {name} parity verified ({len(en_keys)} keys x 4 languages)")

    if name == "Localizable.strings":
        code_keys = set()
        for p in list((root / "ProofSnapApp").rglob("*.swift")) + list((root / "Sources").rglob("*.swift")):
            for m in re.findall(r'L10n\.(?:tr|format)\("([^"]+)"', p.read_text()):
                code_keys.add(m)
        missing_keys = sorted(code_keys - en_keys)
        assert not missing_keys, f"Missing L10n keys: {missing_keys}"
        print(f"OK: All {len(code_keys)} L10n references exist")

from collections import defaultdict
decls = defaultdict(list)
for f in swift_files:
    for idx, line in enumerate(f.read_text().splitlines(), 1):
        m = re.match(r'^(?:public |private |internal |fileprivate )?(?:final )?(?:struct|class|enum|protocol|actor)\s+([A-Za-z_]\w*)', line)
        if m:
            decls[m.group(1)].append(f"{f.as_posix()}:{idx}")
dups = {k: v for k, v in decls.items() if len(v) > 1}
assert not dups, f"Duplicate top-level Swift types found: {dups}"
print("OK: Zero duplicate top-level Swift types")
PY

if grep -rn "import ProofKit" ProofSnapApp/ >/dev/null; then
  echo "FAIL: Found 'import ProofKit' inside ProofSnapApp/"
  exit 1
fi
if grep -rnE "@Observable|#Preview|#Predicate|ContentUnavailableView|\.contentMargins|\.scrollBounceBehavior|navigationDestination\(item:" ProofSnapApp/ Sources/ >/dev/null; then
  echo "FAIL: Found iOS 17+/Swift 5.9+ incompatible API"
  grep -rnE "@Observable|#Preview|#Predicate|ContentUnavailableView|\.contentMargins|\.scrollBounceBehavior|navigationDestination\(item:" ProofSnapApp/ Sources/
  exit 1
fi
echo "OK: Module boundaries & iOS 16 compatibility clean"

echo "=== 7. App Store screenshots (1290x2796) in AppStore/ & docs/assets/ ==="
SHOT_COUNT=0
for lang in en de es fr; do
  for idx in 01 02 03 04 05; do
    for base in "AppStore/Screenshots" "docs/assets/screenshots"; do
      f="$base/$lang/$idx.png"
      if [ ! -f "$f" ]; then
        echo "FAIL: Missing screenshot $f"
        exit 1
      fi
      dims="$(sips -g pixelWidth -g pixelHeight "$f" | awk '/pixelWidth/{w=$2} /pixelHeight/{h=$2} END{print w"x"h}')"
      if [ "$dims" != "1290x2796" ]; then
        echo "FAIL: $f has dimensions $dims (expected 1290x2796)"
        exit 1
      fi
      SHOT_COUNT=$((SHOT_COUNT + 1))
    done
  done
done
echo "OK: All $SHOT_COUNT screenshot copies verified at 1290x2796"

echo "=== 8. docs/ zero broken-image & no ../ path audit ==="
if grep -rn '\.\./' docs/*.html >/dev/null; then
  echo "FAIL: Found forbidden ../ relative path in docs/*.html"
  grep -rn '\.\./' docs/*.html
  exit 1
fi
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [ -x "$CHROME" ]; then
  for page in "docs/index.html" "docs/companycam-alternative.html" "docs/cleaning-photo-app.html" "docs/detailing-photo-app.html" "docs/vorher-nachher-app-handwerker.html" "docs/app-fotos-antes-despues-limpieza.html" "docs/demo.html?screen=onboarding&step=1" "docs/demo.html?screen=jobs" "docs/demo.html?screen=camera" "docs/demo.html?screen=export" "docs/demo.html?screen=social"; do
    dom="$("$CHROME" --headless=new --disable-gpu --no-sandbox --virtual-time-budget=3000 --dump-dom "file://$ROOT/$page" 2>/dev/null)"
    python3 - "$page" "$dom" "$ROOT/docs" << 'PY'
import pathlib, re, sys
page, dom, docs_root = sys.argv[1], sys.argv[2], pathlib.Path(sys.argv[3])
dom_no_script = re.sub(r'<script\b[^>]*>.*?</script>', '', dom, flags=re.S | re.I)
srcs = re.findall(r'<img[^>]+src="([^"]+)"', dom_no_script)
assert srcs, f"No <img> tags found in rendered DOM of {page}"
for s in srcs:
    if s.startswith("data:") or s.startswith("http"):
        continue
    assert not s.startswith("../"), f"Forbidden ../ src in {page}: {s}"
    target = (docs_root / s).resolve()
    assert target.exists() and target.stat().st_size > 0, f"Broken image in {page}: {s} -> {target}"
print(f"OK: {page} ({len(srcs)} images all exist & non-empty)")
PY
  done
fi

if [ -d "/Applications/Xcode.app" ]; then
  echo "=== 9. Xcode detected — running swift test + xcodebuild simulator check ==="
  export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
  swift test
  xcodebuild -project ProofSnap.xcodeproj -scheme ProofSnap -destination 'generic/platform=iOS Simulator' CODE_SIGN_ALLOWED=NO build
  echo "OK: swift test & xcodebuild succeeded"
else
  echo "INFO: Xcode.app not installed yet — skipping xcodebuild (all offline checks passed)"
fi

echo "=== ALL CHECKS PASSED ==="
