import XCTest
@testable import SnapPillCore

final class SnapPillCoreTests: XCTestCase {
    func testMathEvaluatorValidExpressions() {
        XCTAssertEqual(MathEvaluator.tryEvaluate("(125,000 * 3) + 45,000") ?? 0, 420000, accuracy: 1e-6)
        XCTAssertEqual(MathEvaluator.tryEvaluate("2 + 3 * 4") ?? 0, 14, accuracy: 1e-6)
        XCTAssertEqual(MathEvaluator.tryEvaluate("2 ^ 10") ?? 0, 1024, accuracy: 1e-6)
        XCTAssertEqual(MathEvaluator.tryEvaluate("100 × 2.5 =") ?? 0, 250, accuracy: 1e-6)
        XCTAssertEqual(MathEvaluator.formatNumber(420000), "420,000")
    }

    func testMathEvaluatorRejectsNonMath() {
        XCTAssertNil(MathEvaluator.tryEvaluate("2026"))
        XCTAssertNil(MathEvaluator.tryEvaluate("2026-12-31"))
        XCTAssertNil(MathEvaluator.tryEvaluate("0912-345-678"))
        XCTAssertNil(MathEvaluator.tryEvaluate("10 / 0"))
    }

    func testSmartTextAnalyzerCurrencyPrefixAndSuffix() {
        for sample in ["$29.99", "2347$", "2347 $", "50€", "249 USD"] {
            let res = SmartTextAnalyzer.analyze(sample)
            XCTAssertNotNil(res.instantChip, "Failed currency detection for \(sample)")
            XCTAssertTrue(res.instantChip!.label.contains("₫"))
            XCTAssertTrue(res.instantChip!.copyValue.contains("VND"))
        }

        let vnd = SmartTextAnalyzer.analyze("500k")
        XCTAssertNotNil(vnd.instantChip)
        XCTAssertTrue(vnd.instantChip!.label.hasPrefix("≈ $"))
    }

    func testSmartTextAnalyzerColorUrlUnitsAndLanguages() {
        let color = SmartTextAnalyzer.analyze("#6366F1")
        XCTAssertEqual(color.instantChip?.hexColorPreview, "#6366F1")
        XCTAssertEqual(color.instantChip?.copyValue, "rgb(99, 102, 241)")

        let url = SmartTextAnalyzer.analyze("github.com/hoangquocviet-dev/snappill")
        XCTAssertTrue(url.isUrl)
        XCTAssertEqual(url.normalizedUrl, "https://github.com/hoangquocviet-dev/snappill")

        let unit = SmartTextAnalyzer.analyze("10 inches")
        XCTAssertEqual(unit.instantChip?.label, "= 25.4 cm")

        XCTAssertTrue(SmartTextAnalyzer.analyze("Xin chào mọi người trên Threads").isVietnamese)
        XCTAssertFalse(SmartTextAnalyzer.analyze("Hello everyone on macOS").isVietnamese)
        XCTAssertTrue(SmartTextAnalyzer.analyze("const sum = (a, b) => { return a + b; };").looksLikeCode)
    }

    func testConfigRoundTripAndPresets() {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("snappill_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tmp) }

        var cfg = AppConfig()
        cfg.language = .english
        cfg.theme = .light
        cfg.targetTranslateLanguage = "ja"
        cfg.aiProvider = .gemini
        cfg.aiModel = "gemini-2.5-flash"
        cfg.aiApiKey = "test-key"

        ConfigManager.save(cfg, to: tmp)
        let loaded = ConfigManager.load(from: tmp)
        XCTAssertEqual(loaded, cfg)
        XCTAssertEqual(loaded.targetTranslateLanguage, "ja")
        XCTAssertTrue(loaded.hasConfiguredAi)
        XCTAssertTrue(ConfigManager.translateLanguages.contains(where: { $0.code == "auto" }))
        XCTAssertTrue(ConfigManager.translateLanguages.contains(where: { $0.code == "en" }))
        XCTAssertTrue(ConfigManager.translateLanguages.contains(where: { $0.code == "vi" }))

        for preset in ConfigManager.presets {
            XCTAssertFalse(preset.suggestedModels.isEmpty)
            XCTAssertTrue(preset.suggestedModels.contains(where: { $0.id == preset.defaultModel }))
        }
    }
}
