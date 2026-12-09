#if Abandonados
import SwiftUI

/// Lo que se está escribiendo en la sección. Lo guarda `AbandonedPlugin` y no un
/// `@State`: en Windows, una vista con estado dentro del detalle mide 0.
struct AbandonmentDraft {
    var page = ""
    var reason = ""
}

extension Color {
    /// Color del aviso «Abandonado».
    static let inkdAbandoned = Color.red
}

/// O3: sección «Abandonado» del detalle de un libro.
struct AbandonmentSection: View {
    @Binding var abandonment: Abandonment?
    @Binding var draft: AbandonmentDraft

    var body: some View {
        Section(header: Text("Abandonado")) {
            if let current = abandonment {
                Text(current.summary)
                Button("Retomar el libro") {
                    abandonment = nil
                }
            } else {
                TextField("Página en la que lo dejas (opcional)", text: $draft.page)
                TextField("Motivo (opcional)", text: $draft.reason)
                Button("Marcar como abandonado") {
                    abandonment = Abandonment.make(page: draft.page, reason: draft.reason)
                    draft = AbandonmentDraft()
                }
            }
        }
    }
}

#Preview("Sin abandonar") {
    Form { AbandonmentSection(abandonment: .constant(nil), draft: .constant(AbandonmentDraft())) }
}

#Preview("Abandonado") {
    Form {
        AbandonmentSection(
            abandonment: .constant(Abandonment.make(page: "120", reason: "no me enganchó")),
            draft: .constant(AbandonmentDraft()))
    }
}
#endif
