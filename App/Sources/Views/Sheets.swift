import SwiftUI

struct GoToPageView: View {
    @EnvironmentObject private var model: ReaderModel
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Gehe zu Seite")
                .font(.headline)

            Text(L10n.f("1–%d", max(model.pageCount, 1)))
                .font(.caption)
                .foregroundStyle(.secondary)

            TextField("Seitennummer", text: $text)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .focused($isFocused)
                .onSubmit { jump() }

            HStack {
                Spacer()
                Button("Abbrechen") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Springen") { jump() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 300)
        .onAppear {
            text = "\(model.currentPageIndex + 1)"
            isFocused = true
        }
    }

    private func jump() {
        if let number = Int(text.trimmingCharacters(in: .whitespaces)), number > 0 {
            model.jump(toPageNumber: number)
        }
        dismiss()
    }
}

struct PasswordPromptView: View {
    let request: PasswordRequest

    @EnvironmentObject private var model: ReaderModel
    @State private var password = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.secondary)
                Text("Geschütztes PDF")
                    .font(.headline)
            }

            Text(request.title)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            SecureField("Passwort", text: $password)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .focused($isFocused)
                .onSubmit { model.unlock(withPassword: password) }

            if let error = model.passwordError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("Abbrechen") { model.cancelPasswordPrompt() }
                    .keyboardShortcut(.cancelAction)
                Button("Öffnen") { model.unlock(withPassword: password) }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 360)
        .onAppear { isFocused = true }
        .onDisappear { password = "" }
    }
}
