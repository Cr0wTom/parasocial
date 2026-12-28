import Foundation
import XCTest
@testable import ParasocialCore

final class ParasocialCoreTests: XCTestCase {
    func testSliderClampingAndSnapToFive() {
        let clamped = PersonalitySliders(verbosity: -10, snark: 150, proactivity: 40, warmth: 30)
        XCTAssertEqual(clamped.verbosity, 0)
        XCTAssertEqual(clamped.snark, 100)
        XCTAssertEqual(PersonalitySliders.snappedToFive(68.2), 70)
        XCTAssertEqual(PersonalitySliders.snappedToFive(62.4), 60)
        XCTAssertEqual(PersonalitySliders.snappedToFive(104.0), 100)
    }

    func testPresetsExist() {
        XCTAssertEqual(Set(PersonalitySliders.presets.keys), ["DISTANT", "INTERN", "CRITIC", "OBSESSED"])
        XCTAssertEqual(PersonalitySliders.presets["CRITIC"]?.snark, 85)
    }

    func testLocalMemoryStorePersistsAndDeletesAcrossRestarts() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let dbURL = tmpDir.appendingPathComponent("local_test.sqlite")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        do {
            let store1 = try LocalMemoryStore(dbURL: dbURL)
            let msg = FeedMessage(
                id: "m1",
                createdAt: "2026-12-26T10:00:00Z",
                role: "user",
                content: "I prefer unflavored 1kg creatine",
                tier: 0,
                triggerReason: "direct",
                unread: false
            )
            store1.saveMessage(msg)
            let facts = store1.extractAndStoreFacts(from: msg.content)
            XCTAssertEqual(facts.count, 1)
        }

        let store2 = try LocalMemoryStore(dbURL: dbURL)
        let loaded = store2.loadMessages(limit: 10)
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.content, "I prefer unflavored 1kg creatine")
        let profile = store2.livingProfileSummary()
        XCTAssertTrue(profile.contains("unflavored 1kg creatine"))

        if let firstFact = store2.listFacts(limit: 10).first {
            store2.deleteFact(id: firstFact.id)
        }
        XCTAssertTrue(store2.listFacts(limit: 10).isEmpty)
    }

    func testProactivityEngineBudgetMomentExtractionAndQuietHours() async {
        XCTAssertEqual(LocalProactivityEngine.dailyBudget(for: 0), 0)
        XCTAssertEqual(LocalProactivityEngine.dailyBudget(for: 50), 4)
        XCTAssertEqual(LocalProactivityEngine.dailyBudget(for: 100), 8)

        let suiteName = "parasocial.test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let engine = LocalProactivityEngine(defaults: defaults)
        let sliders = PersonalitySliders(snark: 80, proactivity: 15, warmth: 20)
        let first = await engine.scheduleIfAllowed(for: "I have a meeting at 3pm today", sliders: sliders)
        XCTAssertNotNil(first)
        XCTAssertTrue(first?.body.contains("Survive") ?? false)

        // proactivity=15 -> daily budget=1; second attempt on same day is blocked
        let second = await engine.scheduleIfAllowed(for: "Another call at 5pm", sliders: sliders)
        XCTAssertNil(second)

        var comps = DateComponents(year: 2026, month: 6, day: 15, hour: 23, minute: 15)
        let late = Calendar(identifier: .gregorian).date(from: comps)!
        XCTAssertTrue(LocalProactivityEngine.isWithinQuietHours(date: late, startHour: 22, endHour: 8))
        comps.hour = 14
        let midDay = Calendar(identifier: .gregorian).date(from: comps)!
        XCTAssertFalse(LocalProactivityEngine.isWithinQuietHours(date: midDay, startHour: 22, endHour: 8))
    }

    func testOnboardingCalibratorAllCombinationsInBoundsAndStorePersistence() {
        for voice in VoiceVibe.allCases {
            for boundaries in BoundariesVibe.allCases {
                for warmth in WarmthVibe.allCases {
                    let result = OnboardingCalibrator.calibrate(
                        voice: voice,
                        boundaries: boundaries,
                        warmth: warmth,
                        name: "Tom"
                    )
                    let s = result.sliders
                    XCTAssertTrue((0...100).contains(s.verbosity))
                    XCTAssertTrue((0...100).contains(s.snark))
                    XCTAssertTrue((0...100).contains(s.proactivity))
                    XCTAssertTrue((0...100).contains(s.warmth))
                    XCTAssertTrue((0...12).contains(result.dailyNudgeBudget))
                    XCTAssertFalse(result.previewLine.isEmpty)
                    XCTAssertTrue(result.previewLine.contains("Tom"))
                }
            }
        }

        let deadpanHonest = OnboardingCalibrator.calibrate(
            voice: .deadpan, boundaries: .quiet, warmth: .honest
        )
        let warmProactive = OnboardingCalibrator.calibrate(
            voice: .warm, boundaries: .proactive, warmth: .supportive
        )
        XCTAssertGreaterThan(deadpanHonest.sliders.snark, warmProactive.sliders.snark)
        XCTAssertGreaterThan(warmProactive.sliders.proactivity, deadpanHonest.sliders.proactivity)
        XCTAssertGreaterThan(warmProactive.sliders.warmth, deadpanHonest.sliders.warmth)
        XCTAssertGreaterThan(warmProactive.dailyNudgeBudget, deadpanHonest.dailyNudgeBudget)

        let suiteName = "parasocial.onboarding.test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = OnboardingStore(defaults: defaults)
        XCTAssertFalse(store.hasCompletedOnboarding)
        let profile = OnboardingProfile(
            preferredName: "Alex",
            currentFocus: "Finish marathon prep",
            voiceVibe: .analytical,
            boundariesVibe: .balanced,
            warmthVibe: .grounded
        )
        store.markCompleted(profile)
        XCTAssertTrue(store.hasCompletedOnboarding)
        let loaded = store.loadProfile()
        XCTAssertEqual(loaded.preferredName, "Alex")
        XCTAssertEqual(loaded.voiceVibe, .analytical)
        XCTAssertNotNil(loaded.completedAt)

        store.resetOnboarding()
        XCTAssertFalse(store.hasCompletedOnboarding)
        XCTAssertEqual(store.loadProfile().preferredName, "Alex")
    }
}
