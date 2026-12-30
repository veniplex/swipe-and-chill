import SwiftUI

struct SettingsView: View {
    @Environment(Account.self) private var account
    @Environment(Library.self) private var library
    @Environment(Display.self) private var display
    @State private var isSigningIn = false
    @State private var isSigningOut = false
    @State private var isResetting = false
    @State private var isDeleting = false
    @State private var isDeletingForGood = false
    @State private var isBusy = false
    @State private var alert: String?

    var body: some View {
        @Bindable var display = display
        NavigationStack {
            Form {
                if Account.isAvailable { accountSection }
                Section {
                    NavigationLink { ProvidersView() } label: {
                        LabeledContent { count(library.data.providers.count) } label: {
                            Label("Streaming services", systemImage: "tv")
                        }
                    }
                    NavigationLink { HiddenTitlesView(seen: true) } label: {
                        LabeledContent { count(library.seen.count) } label: {
                            Label("Seen it", systemImage: "eye")
                        }
                    }
                    NavigationLink { HiddenTitlesView(seen: false) } label: {
                        LabeledContent { count(library.skipped.count) } label: {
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
                    LanguagePicker()
                }
                Section {
                    Link(destination: AppConfig.sourceCode) { Label("Source code on GitHub", systemImage: "chevron.left.forwardslash.chevron.right") }
                } header: {
                    Text("About")
                } footer: {
                    Text("This app uses the TMDB API but is not endorsed or certified by TMDB. Streaming data by JustWatch.")
                }
                // Far away from signing out, so nobody hits it by accident.
                resetSection
                if account.user != nil { deleteSection }
            }
            .readableWidth(760)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Settings")
        }
        .sheet(isPresented: $isSigningIn) { SignInView() }
        .errorAlert($alert)
    }

    private func count(_ value: Int) -> some View {
        Text(value, format: .number).skeleton(library.isLoadingAccount)
    }

    @ViewBuilder private var accountSection: some View {
        if let user = account.user {
            Section {
                AccountNameField()
                if let email = user.email { LabeledContent("Email", value: email) }
                SyncRow()
                Button("Sign out") { isSigningOut = true }
                    .disabled(isBusy)
                    .alert("Sign out?", isPresented: $isSigningOut) {
                        Button("Sign out", role: .destructive) { account.signOut() }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        if case .synced = library.syncState {
                            Text("Your data stays in your account and is removed from this device.")
                        } else {
                            Text("Not everything is synced yet. The latest changes could be missing in your account.")
                        }
                    }
            } header: {
                Text("Account")
            }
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

    private var resetSection: some View {
        Section {
            Button("Reset swipes", role: .destructive) { isResetting = true }
                .disabled(library.isLoadingAccount || library.data.matches.isEmpty && library.data.hidden.isEmpty)
                .alert("Reset all swipes?", isPresented: $isResetting) {
                    Button("Reset", role: .destructive) { library.reset() }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This deletes all matches and everything under “Seen it” and “Not tonight”. This can’t be undone.")
                }
        } footer: {
            Text("Start over with all titles. Name, streaming services and settings stay.")
        }
        .disabled(isBusy)
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) { isDeleting = true } label: { BusyLabel("Delete account", isBusy: isBusy) }
                .alert("Delete account?", isPresented: $isDeleting) {
                    Button("Continue", role: .destructive) { isDeletingForGood = true }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This deletes all matches, streaming services and seen titles.")
                }
        }
        .disabled(isBusy)
        .alert("Really delete it for good?", isPresented: $isDeletingForGood) {
            Button("Delete for good", role: .destructive, action: delete)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This can’t be undone.")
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

/// Whether this device and the account hold the same data.
private struct SyncRow: View {
    @Environment(Library.self) private var library

    var body: some View {
        switch library.syncState {
        case .syncing:
            LabeledContent { ProgressView() } label: { Label("Syncing …", systemImage: "icloud") }
        case .synced(let date):
            LabeledContent {
                Text(date, format: .dateTime.hour().minute())
            } label: {
                Label { Text("Everything synced") } icon: { Image(systemName: "checkmark.icloud").foregroundStyle(Color.like) }
            }
        case .failed:
            LabeledContent {
                Button("Try again") { Task { await library.refresh() } }
            } label: {
                Label { Text("Not synced") } icon: { Image(systemName: "exclamationmark.icloud").foregroundStyle(Color.skip) }
            }
        }
    }
}

private struct AccountNameField: View {
    @Environment(Library.self) private var library
    @State private var name = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        LabeledContent("Name") {
            if library.isLoadingAccount {
                Text(verbatim: "xxxxxxxx").skeleton()
            } else {
                NameField(name: $name).multilineTextAlignment(.trailing).focused($isFocused)
            }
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
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Pick none to see everything.").foregroundStyle(.secondary)
                ProviderGrid()
            }
            .padding(20)
            .readableWidth(760)
        }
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
