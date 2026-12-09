#if Prestamos
import SwiftUI

/// Lo que se está escribiendo en la sección de préstamo. Lo guarda `LoansPlugin` y no
/// un `@State` de la sección: en Windows, una vista con estado dentro del detalle mide 0.
struct LoanDraft {
    /// Nombre escrito en «Prestar a», antes de pulsar «Prestar».
    var borrower = ""
}

extension Color {
    /// Color del aviso «Prestado a…».
    static let inkdLoan = Color.purple
}

/// O1: sección «Préstamo» del detalle de un libro. Si está prestado muestra a quién y
/// desde cuándo, con un botón para marcarlo como devuelto; si no, permite prestarlo.
struct LoanSection: View {
    @Binding var loan: Loan?
    @Binding var draft: LoanDraft

    var body: some View {
        Section(header: Text("Préstamo")) {
            if let current = loan {
                Text(current.summary)
                DatePicker("Desde", selection: loanDate, displayedComponents: .date)
                Button("Marcar como devuelto") {
                    loan = nil
                }
            } else {
                Text("En casa")
                    .inkdCaption()
                TextField("Prestar a", text: $draft.borrower)
                Button("Prestar") {
                    if let new = Loan.lend(to: draft.borrower) {
                        loan = new
                        draft.borrower = ""
                    }
                }
                .disabled(draft.borrower.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    /// La fecha del préstamo. `Loan.setDate` no admite fechas futuras.
    private var loanDate: Binding<Date> {
        Binding(
            get: { loan?.date ?? Date() },
            set: { loan?.setDate($0) }
        )
    }
}

#Preview("En casa") {
    Form { LoanSection(loan: .constant(nil), draft: .constant(LoanDraft())) }
}

#Preview("Prestado") {
    Form {
        LoanSection(
            loan: .constant(Loan(person: "Lucía", date: Date(timeIntervalSince1970: 1_762_732_800))),
            draft: .constant(LoanDraft()))
    }
}
#endif
