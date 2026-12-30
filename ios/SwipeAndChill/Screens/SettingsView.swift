import SwiftUI

struct SettingsView: View {
    @Environment(Account.self) private var account
    @Environment(Library.self) private var library
    @Environment(Display.self) private var display
    @State private var isSigningIn = false
    @State private var isDeleting = false
    @State private var isBusy = false
    @State private var alert: String?

    var body: some View {
        @Bindable var display = display
        NavigationStack {
            Form {
                if Account.isAvailable { accountSection }
                Section {
                    NavigationLink { ProvidersView() } label: {
                        LabeledContent { Text(library.data.providers.count, format: .number) } label: {
                            Label("Streaming services", systemImage: "tv")
                        }
                    }
                    NavigationLink { HiddenTitlesView(seen: true) } label: {
                        LabeledContent { Text(library.seen.count, format: .number) } label: {
                            Label("Seen it", systemImage: "eye")
                        }
                    }
                    NavigationLink { HiddenTitlesView(seen: false) } label: {
                        LabeledContent { Text(library.skipped.count, format: .number) } label: {
                            Label("Not tonight", systemImage: "moon.zzz")
                        }
                    }
                }
                Section {
                    Picker(selection: $display.theme) {
                        ForEach(Display.Theme.allCases, id: \.self) { Text($0.label) }
                    } label: {
                        Label("Appearance", systemImage: "circle.lefthalf.filled")
                    }
                    Picker(selection: $display.language) {
                        Text("System").tag(String?.none)
                        Text(verbatim: "Deutsch").tag(String?("de"))
                        Text(verbatim: "English").tag(String?("en"))
                    } label: {
                        Label("Language", systemImage: "globe")
                    }
                }
                Section {
                    Link(destination: AppConfig.sourceCode) { Label("Source code on GitHub", systemImage: "chevron.left.forwardslash.chevron.right") }
                } header: {
                    Text("About")
                } footer: {
                    Text("This app uses the TMDB API but is not endorsed or certified by TMDB. Streaming data by JustWatch.")
                }
            }
            .readableWidth(760)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Settings")
        }
        .sheet(isPresented: $isSigningIn) { SignInView() }
        .errorAlert($alert)
    }

    @ViewBuilder private var accountSection: some View {
        if let user = account.user {
            Section {
                AccountNameField()
                if let email = user.email { LabeledContent("Email", value: email) }
                if library.syncFailed {
                    Button("Couldn’t sync with your account. Try again.", systemImage: "exclamationmark.arrow.trianglehead.2.clockwise.rotate.90") {
                        Task { await library.refresh() }
                    }
                }
            } header: {
                Text("Account")
            }
            Section {
                Button("Sign out") { account.signOut() }
                Button("Delete account", role: .destructive) { isDeleting = true }
                    .confirmationDialog("Permanently delete your account with all matches and seen titles?", isPresented: $isDeleting, titleVisibility: .visible) {
                        Button("Delete account", role: .destructive, action: delete)
                    }
            }
            .disabled(isBusy)
        } else {
            Section {
                Button("Sign in") { isSigningIn = true }
            } header: {
                Text("Account")
            } footer: {
                Text("With an account, your matches, streaming services and seen titles follow you between this app and the browser.")
            }
        }
    }

    private func delete() {
        isBusy = true
        Task {
            do { try await account.delete() } catch { alert = ErrorText.message(for: error) }
            isBusy = false
        }
    }
}

private struct AccountNameField: View {
    @Environment(Library.self) private var library
    @State private var name = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        LabeledContent("Name") {
            NameField(name: $name).multilineTextAlignment(.trailing).focused($isFocused)
        }
        .onChange(of: library.data.name, initial: true) { _, new in name = new }
        .onChange(of: isFocused) { _, focused in
            guard !focused else { return }
            if name.isBlank { name = library.data.name } else if name.trimmed != library.data.name { library.setName(name.trimmed) }
        }
    }
}

private struct ProvidersView: View {
    var body: some View {
        Form {
            Section { ProviderRows() } footer: { Text("Pick none to see everything.") }
        }
        .readableWidth(760)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Streaming services")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct HiddenTitlesView: View {
    let seen: Bool
    @Environment(Library.self) private var library
    @State private var detail: TitlePreview?
    @State private var isClearing = false

    private var titles: [HiddenTitle] { seen ? library.seen : library.skipped }

    var body: some View {
        List {
            Section {
                ForEach(titles) { title in
                    Button { detail = TitlePreview(title) } label: {
                        HStack(spacing: 14) {
                            RemoteImage(url: title.posterUrl).frame(width: 44, height: 66).clipShape(.rect(cornerRadius: 8))
                            Text(title.title).font(.headline)
                            Spacer(minLength: 0)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { offsets in offsets.map { titles[$0] }.forEach(library.unhide) }
            } footer: {
                if !titles.isEmpty { hint }
            }
        }
        .animation(.default, value: titles)
        .readableWidth(760)
        .background(Color(.systemGroupedBackground))
        .overlay {
            if titles.isEmpty {
                ContentUnavailableView {
                    Label("Nothing marked yet", systemImage: seen ? "eye" : "moon.zzz")
                } description: {
                    hint
                }
            }
        }
        .navigationTitle(seen ? "Seen it" : "Not tonight")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !titles.isEmpty {
                Button("Remove all", role: .destructive) { isClearing = true }
                    .confirmationDialog("Remove all titles from this list?", isPresented: $isClearing, titleVisibility: .visible) {
                        Button("Remove all", role: .destructive) { library.clearHidden(seen: seen) }
                    }
            }
        }
        .sheet(item: $detail) { TitleSheet(preview: $0) }
    }

    private var hint: Text {
        seen ? Text("These titles won’t come up again.") : Text("Back in the deck after 24 hours.")
    }
}
