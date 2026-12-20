import SwiftUI

struct LoginPrompt: ViewModifier {
    @Binding var busy: Bool
    @Binding var failed: Bool
    @Binding var message: String
    @State private var pending: LoginLink?
    @State private var confirming = false

    func body(content: Content) -> some View {
        content.onOpenURL { url in
            guard !busy, !confirming else { return }
            guard let request = LoginLink(url) else {
                message = "Unsupported link. Only Loading Bay browser login is accepted."
                failed = true
                return
            }
            pending = request
            confirming = true
        }
        .alert("Return to Loading Bay?", isPresented: $confirming) {
            Button("Cancel", role: .cancel) { pending = nil }
            Button("Continue") {
                guard let request = pending else { return }
                pending = nil
                busy = true
                failed = false
                message = "Checking the runtime and returning to Loading Bay…"
                Task {
                    defer { busy = false }
                    do {
                        try await Task.detached { try request.forward(root: Local.current.root) }.value
                        message = "Link sent. Check the login result in Loading Bay."
                    } catch {
                        failed = true
                        message = "Unable to return to Loading Bay. Check the runtime and restart login."
                    }
                }
            }
        } message: {
            Text("Continue only if you just signed in from this Mac and Loading Bay is waiting. Its Windows launcher receives the link as an argument and may record it in its private logs.")
        }
    }
}
