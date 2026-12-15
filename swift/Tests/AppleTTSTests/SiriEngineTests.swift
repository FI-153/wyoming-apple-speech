import Foundation
import Testing

@testable import apple_tts

/// Path of the first installed Siri voice whose `frontend.cfg` forces the hydra frontend
/// (the en-US / en-GB / en-IN family), or nil when none is installed (e.g. on CI).
private func installedHydraVoicePath() -> String? {
    discoverSystemVoices().first { voice in
        let configURL = URL(fileURLWithPath: voice.path)
            .appendingPathComponent("AssetData/frontend.cfg")
        guard
            let data = try? Data(contentsOf: configURL),
            let config = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return false }
        return config["force_hydra_fe"] as? Bool == true
    }?.path
}

@Suite("SiriEngine on-device")
struct SiriEngineOnDeviceTests {

    @Test(
        "synthesizes audio with a hydra-frontend voice",
        .enabled(if: installedHydraVoicePath() != nil, "needs an installed en-US/en-GB/en-IN Siri voice")
    )
    func hydraVoiceSynthesizes() throws {
        let voicePath = try #require(installedHydraVoicePath())
        try SiriEngine.loadFramework()

        let lock = NSLock()
        var audioBytes = 0
        try SiriEngine().synthesize(
            text: "Hello there.",
            voicePath: voicePath,
            rate: 1.0,
            pitch: 1.0,
            volume: 1.0,
            audioHandler: { data in
                lock.lock()
                audioBytes += data.length
                lock.unlock()
            }
        )

        #expect(audioBytes > 0)
    }
}
