#if FechasLectura
import SwiftUI

/// Estado de la sección de fechas. Lo guarda `ReadingDatesPlugin` y no un `@State` de la
/// sección: en Windows, una vista con estado dentro del detalle mide 0.
struct ReadingDatesDraft {
    /// Se ha intentado dejar el fin antes del inicio (el cambio no se guardó).
    var invalidRange = false
}

/// O2: sección «Fechas de lectura» del detalle de un libro. Las fechas se ponen solas al
/// cambiar el estado; aquí se pueden ver y corregir.
struct ReadingDatesSection: View {
    @Binding var dates: ReadingDates
    @Binding var draft: ReadingDatesDraft

    var body: some View {
        Section(header: Text("Fechas de lectura")) {
            if dates.startedAt == nil {
                Text("Se apuntan solas al marcar el libro como «Leyendo» o «Leído».")
                    .inkdCaption()
            }
            if dates.startedAt != nil {
                DatePicker("Empezado", selection: startedAt, displayedComponents: .date)
            }
            if dates.finishedAt != nil {
                DatePicker("Terminado", selection: finishedAt, displayedComponents: .date)
            }
            if draft.invalidRange {
                Text("La fecha de fin no puede ser anterior a la de inicio")
                    .inkdCaption(color: .red)
            }
        }
    }

    private var startedAt: Binding<Date> {
        Binding(
            get: { dates.startedAt ?? Date() },
            set: { draft.invalidRange = !dates.setStartedAt($0) }
        )
    }

    private var finishedAt: Binding<Date> {
        Binding(
            get: { dates.finishedAt ?? Date() },
            set: { draft.invalidRange = !dates.setFinishedAt($0) }
        )
    }
}

#Preview("Sin fechas") {
    Form { ReadingDatesSection(dates: .constant(ReadingDates()), draft: .constant(ReadingDatesDraft())) }
}

#Preview("Leído") {
    Form {
        ReadingDatesSection(
            dates: .constant(ReadingDates(
                startedAt: Date(timeIntervalSince1970: 1_756_684_800),
                finishedAt: Date(timeIntervalSince1970: 1_760_486_400))),
            draft: .constant(ReadingDatesDraft()))
    }
}

#Preview("Rango no válido") {
    Form {
        ReadingDatesSection(
            dates: .constant(ReadingDates(startedAt: Date(timeIntervalSince1970: 1_756_684_800))),
            draft: .constant(ReadingDatesDraft(invalidRange: true)))
    }
}
#endif
