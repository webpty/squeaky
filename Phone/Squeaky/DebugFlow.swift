import Foundation
import SqueakyCore
import SqueakyUI

#if DEBUG
extension DebugHooks {
    /// `--watch-test <card>`: a remembered card is read by itself, and not
    /// again once let go of while it is still in.
    @MainActor
    static func watch(_ model: AppModel) async -> Bool {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--watch-test"), args.count > i + 1 else { return false }
        let card = URL(fileURLWithPath: args[i + 1])
        model.setPhonePerson(name: "Watch")
        guard let owner = model.macOwner else { print("watch: FAILED, no person"); return true }
        var people = UserDefaults.standard.dictionary(forKey: "cardPeople") as? [String: String] ?? [:]
        people["watch-card"] = owner.uuidString
        UserDefaults.standard.set(people, forKey: "cardPeople")
        CardWatch.remember(card, id: "watch-card")
        let watch = CardWatch(model: model)
        watch.start()
        try? await Task.sleep(for: .seconds(5))
        while model.photosBusy || model.saving { try? await Task.sleep(for: .milliseconds(200)) }
        let found = model.source?.id == "watch-card" && !model.rows.isEmpty
        print("  read by itself: \(found), \(model.rows.count) photos")
        model.letGo()
        try? await Task.sleep(for: .seconds(8))
        let stayed = model.source == nil
        print("  not read again once let go of: \(stayed)")
        watch.stop()
        print(found && stayed ? "watch: all passed" : "watch: FAILED")
        return true
    }
}
#endif

#if DEBUG
extension DebugHooks {
    /// `--show-card <card>`: the card read as a remembered one, for a picture
    /// of the Photos tab; the app then runs as usual.
    @MainActor
    static func show(_ model: AppModel) async {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--show-card"), args.count > i + 1 else { return }
        model.setPhonePerson(name: "Show")
        guard let owner = model.macOwner else { return }
        var people = UserDefaults.standard.dictionary(forKey: "cardPeople") as? [String: String] ?? [:]
        people["show-card"] = owner.uuidString
        UserDefaults.standard.set(people, forKey: "cardPeople")
        let source = PhotoSource(id: "show-card", name: "EOS_DIGITAL", url: URL(fileURLWithPath: args[i + 1]), isCard: true)
        // With a track file after it: the camera set and the panel before saving shown.
        if args.count > i + 2, args[i + 2].hasSuffix(".gpx") {
            await model.importFiles([URL(fileURLWithPath: args[i + 2])])
            var camera = Camera(personId: owner, model: "Canon EOS R5m2", zone: .fromPhoto, offsetSeconds: 0)
            camera.offsetSet = Date()
            model.save(camera)
        }
        model.choose(source)
        if args.contains("--save") {
            try? await Task.sleep(for: .seconds(3))
            while model.photosBusy { try? await Task.sleep(for: .milliseconds(200)) }
            model.setTicked(Set(model.rows.map(\.id)), true); await model.savePhotos()
        }
    }
}
#endif

#if DEBUG
extension DebugHooks {
    /// `--pull-test <card> <gpx>`: the card taken away after the first photo
    /// saved; the save must stop there, the rest not marked as failed.
    @MainActor
    static func pull(_ model: AppModel) async -> Bool {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--pull-test"), args.count > i + 2 else { return false }
        let card = URL(fileURLWithPath: args[i + 1]), gpx = URL(fileURLWithPath: args[i + 2])
        model.setPhonePerson(name: "Pull")
        guard let owner = model.macOwner else { return true }
        await model.importFiles([gpx])
        var camera = Camera(personId: owner, model: "Canon EOS R5m2", zone: .fromPhoto, offsetSeconds: 0)
        camera.offsetSet = Date()
        model.save(camera)
        let source = PhotoSource(id: "pull-card", name: "PULLCARD", url: card, isCard: true)
        var people = UserDefaults.standard.dictionary(forKey: "cardPeople") as? [String: String] ?? [:]
        people["pull-card"] = owner.uuidString
        UserDefaults.standard.set(people, forKey: "cardPeople")
        model.choose(source)
        try? await Task.sleep(for: .seconds(1))
        while model.photosBusy { try? await Task.sleep(for: .milliseconds(100)) }
        guard model.source != nil, !model.rows.isEmpty else { print("pull: FAILED, the card was not read"); return true }
        let saving = Task { model.setTicked(Set(model.rows.map(\.id)), true); await model.savePhotos() }
        let until = Date().addingTimeInterval(30)
        while model.results.isEmpty, Date() < until { try? await Task.sleep(for: .milliseconds(20)) }
        let away = card.deletingLastPathComponent().appendingPathComponent(card.lastPathComponent + "-away")
        try? FileManager.default.moveItem(at: card, to: away)
        await saving.value
        try? FileManager.default.moveItem(at: away, to: card)
        let failed = model.results.values.filter { if case .failed = $0 { return true }; return false }.count
        print("  line: \(model.photosLine)")
        print("  \(model.results.count) results, \(failed) failed, card let go: \(model.source == nil)")
        print(failed == 0 && model.results.count < model.rows.count && model.photosLine.hasPrefix("The card stopped answering")
              && model.source == nil ? "pull: all passed" : "pull: FAILED")
        return true
    }
}
#endif
