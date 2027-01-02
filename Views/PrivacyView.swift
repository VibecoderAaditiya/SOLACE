import SwiftUI

/// Shows PRIVACY.md from the app bundle, so the app and the web page never differ.
struct PrivacyView: View {
    private var policy: AttributedString {
        let text = Bundle.main.url(forResource: "PRIVACY", withExtension: "md")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        return (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }

    var body: some View {
        ScrollView {
            Text(policy)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle("Privacy Policy")
    }
}
