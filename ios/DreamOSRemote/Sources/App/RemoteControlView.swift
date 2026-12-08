import SwiftUI
import UIKit

private enum RemotePalette {
    static let black = Color.black
    static let panel = Color(red: 0.055, green: 0.055, blue: 0.065)
    static let button = Color(red: 0.085, green: 0.085, blue: 0.10)
    static let buttonPressed = Color(red: 0.16, green: 0.16, blue: 0.18)
    static let line = Color.white.opacity(0.14)
    static let text = Color(red: 0.96, green: 0.96, blue: 0.98)
    static let muted = Color(red: 0.62, green: 0.62, blue: 0.66)
    static let accent = Color(red: 0.22, green: 0.65, blue: 1.0)
    static let green = Color(red: 0.22, green: 0.82, blue: 0.48)
}

private enum RemoteTab: String, CaseIterable {
    case remote = "Remote"
    case apps = "Apps"
    case more = "More"
    case settings = "Settings"

    var symbol: String {
        switch self {
        case .remote: return "rectangle.portrait"
        case .apps: return "square.grid.2x2"
        case .more: return "ellipsis.circle"
        case .settings: return "gearshape"
        }
    }
}

struct RemoteControlView: View {
    @StateObject private var model: RemoteControlModel
#if DEBUG
    @State private var selectedTab: RemoteTab = ProcessInfo.processInfo.arguments.contains("-dreamOSMorePreview") ? .more : .remote
#else
    @State private var selectedTab: RemoteTab = .remote
#endif
    @State private var showKeyboard = false
    @State private var showNumericKeyboard = false

    init(url: URL, activity: RemoteActivityManager) {
        _model = StateObject(wrappedValue: RemoteControlModel(baseURL: url, activity: activity))
    }

    var body: some View {
        GeometryReader { geometry in
            // Some hosting contexts report an oversized top safe area; cap it to the phone status region.
            let topInset = min(max(geometry.safeAreaInsets.top, 52), 64)
            // The app hides the home indicator, so keep the dock flush to the bottom edge.
            let bottomInset: CGFloat = 0
            let usableHeight = max(0, geometry.size.height - topInset - bottomInset)
            let scale = min(1.16, max(0.72, usableHeight / 720))
            let padSize = min(min(geometry.size.width * 0.63, usableHeight * 0.34), 254 * scale)
            ZStack {
                RemotePalette.black.ignoresSafeArea()
                VStack(spacing: 0) {
                    header(scale: scale)
                        .frame(height: 84 * scale)
                    if model.needsPairing {
                        pairingPanel
                            .frame(maxHeight: .infinity)
                    } else if selectedTab == .apps {
                        appsPage
                            .frame(maxHeight: .infinity)
                    } else if selectedTab == .more {
                        morePage(scale: scale)
                            .frame(maxHeight: .infinity)
                    } else {
                        remotePage(padSize: padSize, scale: scale)
                            .frame(maxHeight: .infinity)
                    }
                    bottomNavigation(scale: scale)
                        .frame(height: 58 * scale)
                }
                .padding(.horizontal, 18 * scale)
                .padding(.top, topInset + 4 * scale)
                .padding(.bottom, bottomInset + 4 * scale)
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
            }
        }
        .ignoresSafeArea(.container, edges: .vertical)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showKeyboard) {
            RemoteKeyboardSheet(model: model, numericOnly: showNumericKeyboard)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("TV control unavailable", isPresented: Binding(
            get: { model.controlError != nil },
            set: { if !$0 { model.controlError = nil } }
        )) {
            Button("OK", role: .cancel) { model.controlError = nil }
        } message: {
            Text(model.controlError ?? "The TV did not accept that control.")
        }
        .task {
            await model.start()
            guard !model.isSimulatorPreview else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                if !Task.isCancelled { await model.refresh() }
            }
        }
    }

    private func header(scale: CGFloat) -> some View {
        HStack(spacing: 10 * scale) {
            Button { model.send("power") } label: {
                Image(systemName: "power")
                    .font(.system(size: 27 * scale, weight: .medium))
                    .foregroundStyle(Color(red: 1, green: 0.16, blue: 0.20))
                    .frame(width: 64 * scale, height: 64 * scale)
                    .background(Color(red: 0.28, green: 0.015, blue: 0.025), in: Circle())
                    .overlay(Circle().stroke(Color.red.opacity(0.58), lineWidth: 1.2))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Power")

            VStack(alignment: .leading, spacing: 4) {
                Text(model.tvName)
                    .font(.system(size: 17 * scale, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(RemotePalette.text)
                HStack(spacing: 7) {
                    Circle()
                        .fill(model.isConnected ? RemotePalette.green : Color.gray)
                        .frame(width: 8, height: 8)
                    Text(model.isConnected ? model.currentApp : "Reconnecting…")
                        .font(.system(size: 13 * scale))
                        .lineLimit(1)
                        .foregroundStyle(RemotePalette.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button { model.send("mute") } label: {
                Image(systemName: model.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 21 * scale, weight: .medium))
                    .foregroundStyle(RemotePalette.text)
                    .frame(width: 52 * scale, height: 52 * scale)
                    .background(RemotePalette.button, in: Circle())
                    .overlay(Circle().stroke(RemotePalette.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.isMuted ? "Unmute" : "Mute")
        }
        .padding(9 * scale)
        .frame(maxWidth: .infinity)
        .background(RemotePalette.panel, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 34, style: .continuous).stroke(RemotePalette.line, lineWidth: 1))
    }

    private func remotePage(padSize: CGFloat, scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            directionPadSection(size: padSize, scale: scale)
            volumeControlBar(scale: scale)
                .padding(.top, 10 * scale)
            brightnessControlBar(scale: scale)
                .padding(.top, 6 * scale)
            Spacer(minLength: 12 * scale)
            screenshotControlRow(scale: scale)
            backButton(scale: scale).padding(.top, 7 * scale)
            Spacer(minLength: 9 * scale)
            screenshotFavoriteDock(scale: scale)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func directionPadSection(size: CGFloat, scale: CGFloat) -> some View {
        directionPad(size: size)
            .frame(maxWidth: .infinity, minHeight: size)
    }

    private func screenshotControlRow(scale: CGFloat) -> some View {
        HStack(spacing: 9 * scale) {
            screenshotRocker(top: "plus", middle: "VOL", bottom: "minus", up: "vol_up", down: "vol_down", scale: scale)
            Spacer(minLength: 0)
            circleCommand("house", command: "home", label: "Home", diameter: 56 * scale)
            circleCommand("playpause.fill", command: "play_pause", label: "Play or pause", diameter: 56 * scale)
            Spacer(minLength: 0)
            screenshotRocker(top: "chevron.up", middle: "CH", bottom: "chevron.down", up: "up", down: "down", scale: scale)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 122 * scale)
    }

    private func screenshotRocker(top: String, middle: String, bottom: String, up: String, down: String, scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            rockerButton(top, command: up, label: middle == "VOL" ? "Volume up" : "Channel up", scale: scale)
            Text(middle)
                .font(.system(size: 9 * scale, weight: .medium))
                .tracking(0.7)
                .foregroundStyle(RemotePalette.muted)
            rockerButton(bottom, command: down, label: middle == "VOL" ? "Volume down" : "Channel down", scale: scale)
        }
        .frame(width: 46 * scale, height: 122 * scale)
        .background(RemotePalette.button, in: Capsule())
        .overlay(Capsule().stroke(RemotePalette.line, lineWidth: 1))
    }

    private func rockerButton(_ symbol: String, command: String, label: String, scale: CGFloat) -> some View {
        let isDirectionArrow = symbol == "chevron.up" || symbol == "chevron.down"
        let arrowShape = RoundedRectangle(cornerRadius: 9 * scale, style: .continuous)
        return Button { model.send(command) } label: {
            Image(systemName: symbol)
                .font(.system(size: 18 * scale, weight: .medium))
                .foregroundStyle(RemotePalette.text)
                .frame(width: isDirectionArrow ? 30 * scale : nil, height: isDirectionArrow ? 30 * scale : nil)
                .background {
                    if isDirectionArrow {
                        arrowShape.fill(Color.white.opacity(0.075))
                    }
                }
                .overlay {
                    if isDirectionArrow {
                        arrowShape.stroke(Color.white.opacity(0.13), lineWidth: 0.8 * scale)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func backButton(scale: CGFloat) -> some View {
        Button { model.send("back") } label: {
            Image(systemName: "arrow.uturn.backward")
                .font(.system(size: 17 * scale, weight: .medium))
                .foregroundStyle(RemotePalette.text)
                .frame(width: 126 * scale, height: 42 * scale)
                .background(RemotePalette.button, in: Capsule())
                .overlay(Capsule().stroke(RemotePalette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back")
    }

    private func screenshotFavoriteDock(scale: CGFloat) -> some View {
        HStack(spacing: 7 * scale) {
            ForEach(model.favoriteApps) { app in
                Button { model.launch(app) } label: {
                    HStack(spacing: 5 * scale) {
                        AppMark(app: app, image: model.icons[app.pkg], size: 25 * scale, useVectorMark: true)
                        Text(app.shortLabel)
                            .font(.system(size: 10 * scale, weight: .semibold))
                            .foregroundStyle(RemotePalette.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    .frame(maxWidth: .infinity, minHeight: 43 * scale)
                    .padding(.horizontal, 4 * scale)
                    .background(Color.black, in: Capsule())
                    .overlay(Capsule().stroke(RemotePalette.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open \(app.label)")
            }
            if model.favoriteApps.isEmpty {
                Text(model.isConnected ? "No shortcuts" : "Waiting for TV")
                    .font(.system(size: 11 * scale))
                    .foregroundStyle(RemotePalette.muted)
                    .frame(maxWidth: .infinity, minHeight: 43 * scale)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func directionPad(size: CGFloat) -> some View {
        let pad = RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
        return ZStack {
            pad.fill(RemotePalette.button)
            pad.fill(.ultraThinMaterial).opacity(0.42)
            pad.fill(LinearGradient(
                colors: [Color.white.opacity(0.10), Color.white.opacity(0.025), Color.black.opacity(0.18)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ))
            pad.strokeBorder(Color.white.opacity(0.19), lineWidth: 1)
            pad.strokeBorder(LinearGradient(
                colors: [Color.white.opacity(0.16), .clear, Color.white.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ), lineWidth: 1)
        }
        .frame(width: size, height: size)
        .contentShape(pad)
        .gesture(DragGesture(minimumDistance: 0).onEnded { value in
            let dx = value.translation.width
            let dy = value.translation.height
            if hypot(dx, dy) < 24 {
                model.send("ok")
            } else {
                model.send(abs(dx) > abs(dy) ? (dx < 0 ? "left" : "right") : (dy < 0 ? "up" : "down"))
            }
        })
        .accessibilityElement()
        .accessibilityLabel("Swipe navigation pad")
        .accessibilityHint("Swipe in a direction to navigate, or tap to select.")
    }

    private func volumeControlBar(scale: CGFloat) -> some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: model.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.system(size: 15 * scale, weight: .medium))
                .foregroundStyle(RemotePalette.muted)
                .frame(width: 20 * scale)
            Slider(value: Binding(
                get: { Double(model.volume) },
                set: { model.previewVolume(Int($0.rounded())) }
            ), in: 0...Double(max(model.maxVolume, 1)), onEditingChanged: { editing in
                if !editing { model.setVolume(model.volume) }
            })
            .tint(.white)
            .frame(height: 30 * scale)
            .accessibilityLabel("TV volume")
            Text("\(model.volume) / \(max(model.maxVolume, 1))")
                .font(.system(size: 11 * scale, weight: .medium, design: .rounded))
                .foregroundStyle(RemotePalette.text)
                .monospacedDigit()
                .frame(minWidth: 42 * scale, alignment: .trailing)
        }
        .padding(.horizontal, 14 * scale)
        .frame(maxWidth: .infinity)
        .frame(height: 50 * scale)
        .background {
            Capsule().fill(RemotePalette.button)
            Capsule().fill(.ultraThinMaterial).opacity(0.22)
        }
        .overlay(Capsule().stroke(RemotePalette.line, lineWidth: 1))
        .frame(maxWidth: .infinity)
    }

    private func brightnessControlBar(scale: CGFloat) -> some View {
        HStack(spacing: 10 * scale) {
            Image(systemName: "sun.max.fill")
                .font(.system(size: 15 * scale, weight: .medium))
                .foregroundStyle(RemotePalette.muted)
                .frame(width: 20 * scale)
            Slider(value: Binding(
                get: { Double(model.brightness) },
                set: { model.previewBrightness(Int($0.rounded())) }
            ), in: 0...100, onEditingChanged: { editing in
                if !editing { model.setBrightness(model.brightness) }
            })
            .tint(.white)
            .frame(height: 30 * scale)
            .disabled(!model.isConnected || !model.brightnessAvailable)
            .accessibilityLabel("TV brightness")
            Text(model.brightnessAvailable ? "\(model.brightness)%" : "TV setup")
                .font(.system(size: 11 * scale, weight: .medium, design: .rounded))
                .foregroundStyle(model.brightnessAvailable ? RemotePalette.text : RemotePalette.muted)
                .monospacedDigit()
                .frame(minWidth: 42 * scale, alignment: .trailing)
        }
        .padding(.horizontal, 14 * scale)
        .frame(maxWidth: .infinity)
        .frame(height: 42 * scale)
        .background {
            Capsule().fill(RemotePalette.button)
            Capsule().fill(.ultraThinMaterial).opacity(0.22)
        }
        .overlay(Capsule().stroke(RemotePalette.line, lineWidth: 1))
        .accessibilityHint(model.brightnessAvailable ? "Slide to adjust the TV display brightness." : "Allow display brightness control in Webmote on the TV.")
    }

    private var controlRow: some View {
        HStack(spacing: 0) {
            volumeRocker
            Spacer(minLength: 8)
            HStack(spacing: 12) {
                circleCommand("arrow.uturn.backward", command: "back", label: "Back", diameter: 68)
                circleCommand("house", command: "home", label: "Home", diameter: 68)
            }
            Spacer(minLength: 8)
            playbackRocker
        }
        .frame(maxWidth: .infinity)
        .frame(height: 142)
    }

    private var volumeRocker: some View {
        VStack(spacing: 4) {
            rockerButton("plus", command: "vol_up", label: "Volume up")
            Text("VOL")
                .font(.system(size: 11, weight: .medium))
                .tracking(1.1)
                .foregroundStyle(RemotePalette.muted)
            rockerButton("minus", command: "vol_down", label: "Volume down")
        }
        .frame(width: 70, height: 140)
        .background(RemotePalette.button, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(RemotePalette.line, lineWidth: 1))
    }

    private var playbackRocker: some View {
        Button { model.send("play_pause") } label: {
            Image(systemName: "playpause.fill")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(RemotePalette.text)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play or pause")
        .frame(width: 64, height: 126)
        .background(RemotePalette.button, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(RemotePalette.line, lineWidth: 1))
    }

    private func rockerButton(_ symbol: String, command: String, label: String) -> some View {
        Button { model.send(command) } label: {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(RemotePalette.text)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func circleCommand(_ symbol: String, command: String, label: String, diameter: CGFloat) -> some View {
        Button { model.send(command) } label: {
            Image(systemName: symbol)
                .font(.system(size: diameter * 0.38, weight: .medium))
                .foregroundStyle(RemotePalette.text)
                .frame(width: diameter, height: diameter)
                .background(RemotePalette.button, in: Circle())
                .overlay(Circle().stroke(RemotePalette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var favoriteDock: some View {
        HStack(spacing: 9) {
            ForEach(model.favoriteApps) { app in
                appShortcut(app)
            }
            if model.favoriteApps.isEmpty {
                Text(model.isConnected ? "No favorite apps found" : "Waiting for TV")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(RemotePalette.muted)
                    .frame(maxWidth: .infinity, minHeight: 54)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func appShortcut(_ app: TVApp) -> some View {
        Button { model.launch(app) } label: {
            HStack(spacing: 7) {
                AppMark(app: app, image: model.icons[app.pkg], size: 36)
                Text(app.shortLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .foregroundStyle(RemotePalette.text)
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, 5)
            .background(Color.black, in: Capsule())
            .overlay(Capsule().stroke(RemotePalette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open \(app.label)")
    }

    private var appsPage: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(model.apps) { app in
                    Button { model.launch(app) } label: {
                        VStack(spacing: 10) {
                            AppMark(app: app, image: model.icons[app.pkg], size: 62)
                                .frame(maxWidth: .infinity, minHeight: 96)
                                .background(Color.black, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(RemotePalette.line, lineWidth: 1))
                            Text(app.label)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(RemotePalette.text)
                                .lineLimit(1)
                        }
                        .padding(10)
                        .background(RemotePalette.panel, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .task { await model.loadIcon(for: app) }
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 12)
        }
        .overlay {
            if model.apps.isEmpty {
                if model.appsLoaded {
                    Text(model.isConnected ? "No apps found on this TV" : "Waiting for TV")
                        .font(.system(size: 14))
                        .foregroundStyle(RemotePalette.muted)
                } else {
                    ProgressView().tint(.white)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func morePage(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14 * scale) {
            VStack(alignment: .leading, spacing: 5 * scale) {
                Text("More")
                    .font(.system(size: 25 * scale, weight: .semibold))
                    .foregroundStyle(RemotePalette.text)
                Text("Quick controls for your TV")
                    .font(.system(size: 13 * scale))
                    .foregroundStyle(RemotePalette.muted)
            }
            .padding(.bottom, 4 * scale)

            moreActionCard(
                symbol: "square.stack.3d.up",
                title: "Recent Apps",
                detail: "Open the TV’s recent apps",
                scale: scale
            ) {
                model.send("recents")
            }
            moreActionCard(
                symbol: "keyboard",
                title: "Keyboard",
                detail: "Type text on your TV",
                scale: scale
            ) {
                showNumericKeyboard = false
                showKeyboard = true
            }
            moreActionCard(
                symbol: "123",
                title: "Number Pad",
                detail: "Enter numbers with the phone keypad",
                scale: scale
            ) {
                showNumericKeyboard = true
                showKeyboard = true
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20 * scale)
        .padding(.top, 22 * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func moreActionCard(
        symbol: String,
        title: String,
        detail: String,
        scale: CGFloat,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14 * scale) {
                Group {
                    if symbol == "123" {
                        Text(symbol)
                            .font(.system(size: 15 * scale, weight: .semibold, design: .rounded))
                            .foregroundStyle(RemotePalette.text)
                    } else {
                        Image(systemName: symbol)
                            .font(.system(size: 21 * scale, weight: .medium))
                            .foregroundStyle(RemotePalette.text)
                    }
                }
                .frame(width: 48 * scale, height: 48 * scale)
                .background(RemotePalette.button, in: RoundedRectangle(cornerRadius: 15 * scale, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 15 * scale, style: .continuous).stroke(RemotePalette.line, lineWidth: 1))

                VStack(alignment: .leading, spacing: 4 * scale) {
                    Text(title)
                        .font(.system(size: 15 * scale, weight: .semibold))
                        .foregroundStyle(RemotePalette.text)
                    Text(detail)
                        .font(.system(size: 11 * scale))
                        .foregroundStyle(RemotePalette.muted)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12 * scale, weight: .semibold))
                    .foregroundStyle(RemotePalette.muted)
            }
            .padding(14 * scale)
            .background(RemotePalette.panel, in: RoundedRectangle(cornerRadius: 22 * scale, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22 * scale, style: .continuous).stroke(RemotePalette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title). \(detail)")
    }

    private var pairingPanel: some View {
        VStack(spacing: 15) {
            Image(systemName: "tv")
                .font(.system(size: 28))
                .foregroundStyle(RemotePalette.text)
            Text("Pair with \(model.tvName)")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(RemotePalette.text)
            Text("Enter the PIN shown by Webmote on your TV.")
                .font(.system(size: 14))
                .foregroundStyle(RemotePalette.muted)
                .multilineTextAlignment(.center)
            TextField("6-digit PIN", text: $model.pin)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .multilineTextAlignment(.center)
                .font(.system(size: 24, weight: .medium, design: .rounded).monospacedDigit())
                .tint(.white)
                .padding(14)
                .background(RemotePalette.button, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(RemotePalette.line, lineWidth: 1))
            if let error = model.errorMessage {
                Text(error).font(.system(size: 13)).foregroundStyle(.red).multilineTextAlignment(.center)
            }
            Button { Task { await model.pair() } } label: {
                HStack(spacing: 8) {
                    if model.isPairing { ProgressView().tint(.black) }
                    Text(model.isPairing ? "Pairing…" : "Pair")
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(RemotePalette.text, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            }
            .disabled(model.isPairing || model.pin.count < 4)
            .buttonStyle(.plain)
        }
        .padding(22)
        .frame(maxWidth: 380)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func bottomNavigation(scale: CGFloat) -> some View {
        HStack(spacing: 3 * scale) {
            ForEach(RemoteTab.allCases, id: \.self) { tab in
                Button {
                    switch tab {
                    case .remote:
                        selectedTab = .remote
                    case .apps:
                        selectedTab = .apps
                        Task { await model.loadApps() }
                    case .more:
                        selectedTab = .more
                    case .settings:
                        model.send("settings")
                    }
                } label: {
                    VStack(spacing: 3 * scale) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 18 * scale, weight: .medium))
                        Text(tab.rawValue)
                            .font(.system(size: 10 * scale, weight: .medium))
                    }
                    .foregroundStyle(selectedTab == tab ? RemotePalette.accent : RemotePalette.muted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(selectedTab == tab ? Color.white.opacity(0.055) : .clear, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4 * scale)
        .background(RemotePalette.panel, in: Capsule())
        .overlay(Capsule().stroke(RemotePalette.line, lineWidth: 1))
    }
}

private struct AppMark: View {
    let app: TVApp
    let image: UIImage?
    var size: CGFloat
    var useVectorMark = false

    var body: some View {
        Group {
            if useVectorMark {
                if app.inputID != nil {
                    Image("PlayStationMark")
                        .resizable()
                        .scaledToFit()
                        .padding(size * 0.14)
                        .foregroundStyle(RemotePalette.text)
                } else if app.label.localizedCaseInsensitiveContains("youtube") {
                    Image(systemName: "play.rectangle.fill")
                        .resizable()
                        .scaledToFit()
                        .padding(size * 0.10)
                        .foregroundStyle(RemotePalette.text)
                } else if app.label.localizedCaseInsensitiveContains("netflix") {
                    Text("N")
                        .font(.system(size: size * 0.86, weight: .heavy, design: .serif))
                        .foregroundStyle(RemotePalette.text)
                        .minimumScaleFactor(0.7)
                } else if app.label.localizedCaseInsensitiveContains("prime") {
                    Text("prime")
                        .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                        .foregroundStyle(RemotePalette.text)
                        .minimumScaleFactor(0.65)
                } else {
                    Text(app.fallbackMark)
                        .font(.system(size: size * 0.44, weight: .bold, design: .rounded))
                        .foregroundStyle(RemotePalette.text)
                }
            } else if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.12)
            } else {
                Text(app.fallbackMark)
                    .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                    .foregroundStyle(RemotePalette.text)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(4)
            }
        }
        .frame(width: size, height: size)
        .background(Color.black)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.23, style: .continuous))
        .accessibilityHidden(true)
    }
}

private struct RemoteKeyboardSheet: View {
    @ObservedObject var model: RemoteControlModel
    let numericOnly: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(numericOnly ? "Enter a number" : "Type on the TV")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(RemotePalette.text)
            TextField("Enter text", text: $text)
                .textFieldStyle(.roundedBorder)
                .keyboardType(numericOnly ? .numberPad : .default)
                .submitLabel(.send)
                .onSubmit { submit() }
            Button("Send") { submit() }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(RemotePalette.text, in: RoundedRectangle(cornerRadius: 15))
            Spacer(minLength: 0)
        }
        .padding(22)
        .padding(.top, 12)
        .background(RemotePalette.black.ignoresSafeArea())
    }

    private func submit() {
        guard !text.isEmpty else { return }
        model.sendText(text)
        text = ""
        dismiss()
    }
}

private struct TVApp: Decodable, Identifiable {
    let label: String
    let pkg: String
    var inputID: String? = nil
    var id: String { inputID.map { "input:\($0)" } ?? "app:\(pkg)" }

    var shortLabel: String {
        if inputID != nil { return "PlayStation" }
        if label.localizedCaseInsensitiveContains("prime") { return "Prime Video" }
        if label.localizedCaseInsensitiveContains("youtube") { return "YouTube" }
        if label.localizedCaseInsensitiveContains("netflix") { return "Netflix" }
        return label
    }

    var fallbackMark: String {
        if inputID != nil { return "PS" }
        if label.localizedCaseInsensitiveContains("netflix") { return "N" }
        if label.localizedCaseInsensitiveContains("youtube") { return "▶" }
        if label.localizedCaseInsensitiveContains("prime") { return "prime" }
        return String(label.prefix(1)).uppercased()
    }
}

private struct TVStatus: Decodable {
    let tv: String?
    let app: String?
    let volume: Int?
    let maxVolume: Int?
    let muted: Bool?
    let brightness: Int?
    let brightnessAvailable: Bool?

    enum CodingKeys: String, CodingKey {
        case tv, app, volume, muted, brightness, brightnessAvailable
        case maxVolume = "max"
    }
}

@MainActor
private final class RemoteControlModel: ObservableObject {
    @Published var tvName = "TCL Android TV"
    @Published var currentApp = "Connecting…"
    @Published var volume = 0
    @Published var maxVolume = 100
    @Published var brightness = 50
    @Published var brightnessAvailable = false
    @Published var isMuted = false
    @Published var isConnected = false
    @Published var needsPairing = false
    @Published var pin = ""
    @Published var errorMessage: String?
    @Published var isPairing = false
    @Published var controlError: String?
    @Published private(set) var apps: [TVApp] = []
    @Published private(set) var icons: [String: UIImage] = [:]
    @Published private(set) var appsLoaded = false

    private let baseURL: URL
    private let activity: RemoteActivityManager
    let isSimulatorPreview: Bool
    private var key: String?
    private var volumeTask: Task<Void, Never>?
    private var brightnessTask: Task<Void, Never>?

    var favoriteApps: [TVApp] {
        let wanted = [("youtube", "YouTube"), ("netflix", "Netflix")]
        let installed = wanted.compactMap { token, _ in apps.first { $0.label.localizedCaseInsensitiveContains(token) } }
        return installed + [TVApp(label: "PlayStation", pkg: "", inputID: "HDMI1")]
    }

    init(baseURL: URL, activity: RemoteActivityManager) {
        self.baseURL = baseURL
        self.activity = activity
        #if DEBUG
        isSimulatorPreview = ProcessInfo.processInfo.arguments.contains("-dreamOSSimulatorPreview")
        #else
        isSimulatorPreview = false
        #endif
        if isSimulatorPreview {
            currentApp = "Simulator Preview"
            volume = 25
            brightness = 62
            brightnessAvailable = true
            apps = [
                TVApp(label: "YouTube", pkg: "com.google.android.youtube.tv"),
                TVApp(label: "Netflix", pkg: "com.netflix.ninja")
            ]
            appsLoaded = true
            return
        }
        if let saved = TVConnectionStore.load(), saved.baseURL.host == baseURL.host, saved.baseURL.port == baseURL.port {
            key = saved.key
        } else {
            needsPairing = true
        }
    }

    func start() async {
        if isSimulatorPreview {
            needsPairing = false
            return
        }
        guard key != nil else {
            needsPairing = true
            currentApp = "Pairing needed"
            return
        }
        needsPairing = false
        await refresh()
        if isConnected { await loadApps() }
    }

    func refresh() async {
        guard key != nil else { return }
        do {
            let (data, _) = try await request(path: ["api", "status"])
            let status = try JSONDecoder().decode(TVStatus.self, from: data)
            tvName = status.tv ?? tvName
            currentApp = status.app ?? "Connected"
            volume = status.volume ?? volume
            maxVolume = max(1, status.maxVolume ?? maxVolume)
            brightness = min(100, max(0, status.brightness ?? brightness))
            brightnessAvailable = status.brightnessAvailable ?? false
            isMuted = (status.muted ?? isMuted) || (status.volume == 0)
            isConnected = true
            await activity.update(tvName: tvName, application: currentApp, volume: volume, maxVolume: maxVolume, connected: true)
        } catch RemoteRequestError.unauthorized {
            key = nil
            TVConnectionStore.clear()
            needsPairing = true
            isConnected = false
            currentApp = "Pairing needed"
        } catch {
            isConnected = false
            currentApp = "Reconnecting…"
            await activity.update(tvName: tvName, application: "Offline", volume: volume, maxVolume: maxVolume, connected: false)
        }
    }

    func loadApps() async {
        guard key != nil, !appsLoaded else { return }
        do {
            let (data, _) = try await request(path: ["api", "apps"])
            apps = try JSONDecoder().decode([TVApp].self, from: data)
            appsLoaded = true
            for app in favoriteApps { await loadIcon(for: app) }
        } catch RemoteRequestError.unauthorized {
            await refresh()
        } catch {
            // Keep the remote usable when the TV app list is temporarily unavailable.
        }
    }

    func loadIcon(for app: TVApp) async {
        guard app.inputID == nil, icons[app.pkg] == nil, key != nil else { return }
        do {
            let (data, _) = try await request(path: ["api", "icon", app.pkg + ".png"])
            if let image = UIImage(data: data) { icons[app.pkg] = image }
        } catch {
            // The black tile falls back to a clean letter mark if the TV has no banner icon.
        }
    }

    func pair() async {
        guard pin.count >= 4 else { return }
        isPairing = true
        errorMessage = nil
        do {
            let (data, statusCode) = try await request(path: ["api", "pair"], method: "POST", body: ["pin": pin], includeKey: false, allowHTTPError: true)
            let payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            guard statusCode == 200, let newKey = payload?["key"] as? String else {
                errorMessage = payload?["error"] as? String ?? "Pairing failed. Check the PIN on the TV."
                isPairing = false
                return
            }
            key = newKey
            _ = TVConnectionStore.save(baseURL: baseURL, key: newKey)
            needsPairing = false
            pin = ""
            isPairing = false
            await start()
        } catch {
            errorMessage = error.localizedDescription
            isPairing = false
        }
    }

    func send(_ command: String) {
        guard key != nil else { return }
        haptic()
        let oldMuteState = isMuted
        if command == "mute" { isMuted.toggle() }
        Task {
            do {
                _ = try await request(path: ["api", "key"], method: "POST", body: ["key": command])
                if command.hasPrefix("vol") || command == "mute" { await refresh() }
            } catch RemoteRequestError.unauthorized {
                if command == "mute" { isMuted = oldMuteState }
                await refresh()
            } catch {
                if command == "mute" { isMuted = oldMuteState }
                controlError = error.localizedDescription
            }
        }
    }

    func previewVolume(_ newValue: Int) {
        volume = min(max(newValue, 0), max(maxVolume, 1))
    }

    func setVolume(_ newValue: Int) {
        previewVolume(newValue)
        volumeTask?.cancel()
        haptic()
        volumeTask = Task {
            do {
                try await Task.sleep(nanoseconds: 180_000_000)
                _ = try await request(path: ["api", "volume"], method: "POST", body: ["level": volume])
                await refresh()
            } catch { }
        }
    }

    func previewBrightness(_ value: Int) {
        brightness = min(max(value, 0), 100)
        scheduleBrightness(brightness, delay: 120_000_000)
    }

    func setBrightness(_ value: Int) {
        previewBrightness(value)
        haptic()
        scheduleBrightness(brightness, delay: 0)
    }

    private func scheduleBrightness(_ value: Int, delay: UInt64) {
        brightnessTask?.cancel()
        brightnessTask = Task {
            if delay > 0 { try? await Task.sleep(nanoseconds: delay) }
            guard !Task.isCancelled else { return }
            do {
                _ = try await request(path: ["api", "brightness"], method: "POST", body: ["level": value])
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                controlError = error.localizedDescription
            }
        }
    }

    func launch(_ app: TVApp) {
        haptic()
        Task {
            do {
                if let inputID = app.inputID {
                    _ = try await request(path: ["api", "input"], method: "POST", body: ["id": inputID])
                } else {
                    _ = try await request(path: ["api", "launch"], method: "POST", body: ["pkg": app.pkg])
                }
                try? await Task.sleep(nanoseconds: 700_000_000)
                await refresh()
            } catch { }
        }
    }

    func sendText(_ text: String) {
        guard !text.isEmpty else { return }
        haptic()
        Task {
            do { _ = try await request(path: ["api", "text"], method: "POST", body: ["text": text]) }
            catch { }
        }
    }

    private func request(path: [String], method: String = "GET", body: [String: Any]? = nil,
                         includeKey: Bool = true, allowHTTPError: Bool = false) async throws -> (Data, Int) {
        let url = path.reduce(baseURL) { $0.appendingPathComponent($1) }
        var request = URLRequest(url: url, timeoutInterval: 9)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if includeKey, let key { request.setValue(key, forHTTPHeaderField: "X-Webmote-Key") }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw RemoteRequestError.invalidResponse }
        if allowHTTPError { return (data, response.statusCode) }
        if response.statusCode == 401 { throw RemoteRequestError.unauthorized }
        guard (200..<300).contains(response.statusCode) else {
            let payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            throw RemoteRequestError.server(response.statusCode, payload?["error"] as? String ?? "TV request failed.")
        }
        let payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        if payload?["ok"] as? Bool == false {
            throw RemoteRequestError.server(response.statusCode, payload?["error"] as? String ?? "The TV did not accept that control.")
        }
        return (data, response.statusCode)
    }

    private func haptic() {
        let feedback = UIImpactFeedbackGenerator(style: .heavy)
        feedback.prepare()
        feedback.impactOccurred(intensity: 0.85)
    }
}

private enum RemoteRequestError: LocalizedError {
    case unauthorized
    case invalidResponse
    case server(Int, String)

    var errorDescription: String? {
        switch self {
        case .unauthorized: return "Pair with the TV again."
        case .invalidResponse: return "The TV returned an invalid response."
        case let .server(code, message): return code == 429 ? "Too many attempts. Wait a moment and try again." : message
        }
    }
}
