#if ObjetivoAnual
import SwiftUI

/// Original Objetivo anual: sección debajo de la lista. Recibe el objetivo ya calculado,
/// no el plugin, para que la vista solo se ocupe de presentarlo.
struct ReadingGoalSection: View {
    let goal: ReadingGoal

    var body: some View {
        Section(header: Text("Objetivo anual")) {
            Text(goal.summary)
            ProgressView(value: Double(goal.percentage), total: 100)
        }
    }
}

// Vistas previas: año y fechas fijos (junio de 2026), así no cambian con el día de hoy.

private let fechaDeEjemplo = Date(timeIntervalSince1970: 1_781_000_000)

#Preview("Sin empezar") {
    List {
        ReadingGoalSection(goal: ReadingGoal(target: 12, finishedDates: [], year: 2026))
    }
}

#Preview("A medias") {
    List {
        ReadingGoalSection(goal: ReadingGoal(
            target: 20, finishedDates: Array(repeating: fechaDeEjemplo, count: 7), year: 2026))
    }
}

#Preview("Conseguido") {
    List {
        ReadingGoalSection(goal: ReadingGoal(
            target: 5, finishedDates: Array(repeating: fechaDeEjemplo, count: 6), year: 2026))
    }
}
#endif
