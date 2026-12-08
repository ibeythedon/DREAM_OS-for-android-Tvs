import SwiftUI

struct ContentView: View {
    @ObservedObject var activity: RemoteActivityManager
    @AppStorage("tvAddress") private var savedAddress = ""
    @State private var addressDraft = ""
    @State private var showAddressEntry = false
    @State private var errorText: String?

    private var tvURL: URL? {
        let value = savedAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        let normalized = value.contains("://") ? value : "http://\(value)"
        guard let url = URL(string: normalized),
              ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
              url.host != nil else { return nil }
        return url
    }

    var body: some View {
        ZStack {
            Color(red: 0.027, green: 0.047, blue: 0.078).ignoresSafeArea()
            if let url = tvURL, !showAddressEntry {
                WebRemoteView(url: url, activity: activity)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .ignoresSafeArea(.all)
            } else {
                addressEntry
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.027, green: 0.047, blue: 0.078))
        .ignoresSafeArea(.all)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            addressDraft = savedAddress
            if tvURL == nil { showAddressEntry = true }
        }
    }

    private var addressEntry: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            Image(systemName: "appletv.fill")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(Color(red: 0.72, green: 0.83, blue: 1))
            Text("DreamOS Remote")
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
            Text("Enter the Webmote address shown on your TV. Your phone and TV need to be on the same Wi-Fi.")
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.67))
            TextField("192.168.1.20:8080", text: $addressDraft)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .padding(16)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.16)))
                .foregroundStyle(.white)
            if let errorText {
                Text(errorText).font(.footnote).foregroundStyle(.red.opacity(0.9))
            }
            Button {
                saveAddress()
            } label: {
                Text("Connect")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(Color(red: 0.72, green: 0.83, blue: 1), in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(Color(red: 0.04, green: 0.08, blue: 0.14))
            }
            .buttonStyle(.plain)
            Spacer()
            Spacer().frame(height: 12)
        }
        .padding(.horizontal, 26)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            LinearGradient(colors: [Color(red: 0.09, green: 0.15, blue: 0.23), Color(red: 0.02, green: 0.035, blue: 0.06)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
    }

    private func saveAddress() {
        let value = addressDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = value.contains("://") ? value : "http://\(value)"
        guard let url = URL(string: normalized),
              ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
              url.host != nil else {
            errorText = "Enter a TV address such as 192.168.1.20:8080."
            return
        }
        errorText = nil
        savedAddress = normalized
        showAddressEntry = false
    }
}
