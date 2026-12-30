import SwiftUI

extension View {
    /// The one main action of a screen.
    func primaryAction() -> some View {
        buttonStyle(.glassProminent).tint(.brandFill).controlSize(.extraLarge).buttonSizing(.flexible)
            .fontWeight(.semibold)
    }

    func secondaryAction() -> some View {
        buttonStyle(.glass).controlSize(.extraLarge).buttonSizing(.flexible)
            .fontWeight(.medium)
    }

    /// Keeps lines readable and buttons reachable on iPad.
    func readableWidth(_ width: CGFloat = 520) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }

    /// Main action pinned below scrolling content.
    func bottomAction(@ViewBuilder _ content: () -> some View) -> some View {
        safeAreaBar(edge: .bottom) {
            content().readableWidth().padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 8)
        }
        .scrollEdgeEffectStyle(.soft, for: .bottom)
    }

    /// Shows a failed action's message until dismissed.
    func errorAlert(_ message: Binding<String?>) -> some View {
        alert("That didn’t work", isPresented: Binding { message.wrappedValue != nil } set: { if !$0 { message.wrappedValue = nil } }) {
            Button("OK") {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}

/// Closes a game or room, asking first when something would be lost.
struct LeaveButton: View {
    let title: LocalizedStringKey
    let needsConfirmation: Bool
    let action: () -> Void
    @State private var isAsking = false

    var body: some View {
        Button(role: .close) {
            if needsConfirmation { isAsking = true } else { action() }
        }
        .confirmationDialog(title, isPresented: $isAsking, titleVisibility: .visible) {
            Button("Leave", role: .destructive, action: action)
        }
    }
}
