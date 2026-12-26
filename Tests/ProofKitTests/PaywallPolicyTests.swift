import XCTest
@testable import ProofKit

final class PaywallPolicyTests: XCTestCase {
    private func makeJob(isSample: Bool = false, index: Int) -> Job {
        Job(reportNumber: "PS-2026-000\(index)", clientName: "Client \(index)", isSample: isSample)
    }

    func testFreeJobLimitExcludesSampleJobs() {
        let jobs = [
            makeJob(isSample: true, index: 0),
            makeJob(index: 1),
            makeJob(index: 2)
        ]
        XCTAssertTrue(PaywallPolicy.canCreateJob(existingJobs: jobs, isPro: false))
        XCTAssertEqual(PaywallPolicy.remainingFreeJobs(existingJobs: jobs, isPro: false), 1)

        let threeRealJobs = jobs + [makeJob(index: 3)]
        XCTAssertFalse(PaywallPolicy.canCreateJob(existingJobs: threeRealJobs, isPro: false))
        XCTAssertEqual(PaywallPolicy.remainingFreeJobs(existingJobs: threeRealJobs, isPro: false), 0)
        XCTAssertTrue(PaywallPolicy.canCreateJob(existingJobs: threeRealJobs, isPro: true))
        XCTAssertNil(PaywallPolicy.remainingFreeJobs(existingJobs: threeRealJobs, isPro: true))
    }

    func testProFeatureGatesRespectEntitlement() {
        for feature in ProFeature.allCases {
            XCTAssertFalse(PaywallPolicy.isFeatureAllowed(feature, isPro: false), "Expected \(feature) to be locked for free tier")
            XCTAssertTrue(PaywallPolicy.isFeatureAllowed(feature, isPro: true), "Expected \(feature) to be unlocked for pro tier")
        }
        XCTAssertFalse(PaywallPolicy.stampsAppAdWatermarkOnFreePDF)
    }
}
