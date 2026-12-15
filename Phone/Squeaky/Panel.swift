import SqueakyCore
import SqueakyUI
import SwiftUI
import UIKit

// The centred panel of David's other apps (Countries, Feedy, Keep Wine,
// Beary), in place of Apple's alert wherever it would need Cancel (1.0.13,
// David: never Cancel to close a panel, always an X). It opens in a window
// of its own, so it sits above sheets as well.

struct PanelChoice {
    var title: String
    /// Red when it removes or deletes something.
    var destroys = false
    var action: () -> Void
}

struct PanelQuestion {
    var title: String
    var message = ""
    var choices: [PanelChoice]
    /// Run when closed with the X or a tap beside it.
    var onClose: () -> Void = {}
}

@MainActor
enum Panel {
    private static var window: UIWindow?

    static func show(_ question: PanelQuestion, closed: @escaping () -> Void = {}) {
        guard window == nil,
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive })
                ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        else { return }
        let w = UIWindow(windowScene: scene)
        w.windowLevel = .alert
        w.backgroundColor = .clear
        w.overrideUserInterfaceStyle = scene.windows.first(where: \.isKeyWindow)?.traitCollection.userInterfaceStyle ?? .unspecified
        w.tintColor = UIColor(Color.heroBlue)
        let host = UIHostingController(rootView: CentredPanel(question: question) { choice in
            hide()
            closed()
            if let choice { choice.action() } else { question.onClose() }
        })
        host.view.backgroundColor = .clear
        w.rootViewController = host
        w.alpha = 0
        w.makeKeyAndVisible()
        UIView.animate(withDuration: 0.15) { w.alpha = 1 }
        window = w
    }

    private static func hide() {
        guard let w = window else { return }
        window = nil
        UIView.animate(withDuration: 0.15, animations: { w.alpha = 0 }) { _ in w.isHidden = true }
    }
}

extension View {
    /// Shows the panel while `isPresented` is true, and sets it back to false when it closes.
    func panel(_ isPresented: Binding<Bool>, _ question: @escaping () -> PanelQuestion) -> some View {
        onChange(of: isPresented.wrappedValue, initial: true) { _, on in
            if on { Panel.show(question()) { isPresented.wrappedValue = false } }
        }
    }
}

struct CentredPanel: View {
    let question: PanelQuestion
    /// The choice made, or nil when closed with the X or a tap beside it.
    let close: (PanelChoice?) -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
                .onTapGesture { close(nil) }
            VStack(spacing: 6) {
                Text(question.title).font(.headline)
                    .padding(.horizontal, 36)
                if !question.message.isEmpty {
                    Text(question.message).font(.subheadline).foregroundStyle(.secondary)
                }
                buttons.padding(.top, 22)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 26)
            .padding(.vertical, 32)
            .frame(maxWidth: 360)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .overlay(alignment: .topLeading) {
                Button { close(nil) } label: {
                    Image(systemName: "xmark").font(.system(size: 19, weight: .medium)).frame(width: 44, height: 44).glassCircle()
                }
                .tint(.primary)
                .accessibilityLabel(Words.t("Close"))
                .padding(12)
            }
            .padding(.horizontal, 28)
        }
    }

    /// Side by side for two, one under the other for more.
    @ViewBuilder var buttons: some View {
        let all = Array(question.choices.enumerated())
        if all.count <= 2 {
            HStack(spacing: 12) { ForEach(all, id: \.offset) { button($0.offset, $0.element) } }
        } else {
            VStack(spacing: 12) { ForEach(all, id: \.offset) { button($0.offset, $0.element) } }
        }
    }

    func button(_ index: Int, _ choice: PanelChoice) -> some View {
        let first = index == 0
        return Button { close(choice) } label: {
            Text(choice.title)
                .font(.body.weight(.semibold))
                .lineLimit(1)
                .foregroundStyle(first || choice.destroys ? Color.white : Color.primary)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(choice.destroys ? Color.red : first ? Color.heroBlue : Color.primary.opacity(0.14), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

extension View {
    @ViewBuilder func glassCircle() -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.interactive(), in: Circle())
        } else {
            background(.regularMaterial, in: Circle())
        }
    }
}

/// Opens the iPhone's Settings for Squeaky.
@MainActor func openIPhoneSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
}
