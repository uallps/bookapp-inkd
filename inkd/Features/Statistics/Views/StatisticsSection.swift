#if Estadisticas
import SwiftUI

/// F5: sección «Estadísticas» debajo de la lista. Recibe el resultado ya calculado,
/// no el plugin, para que la vista solo se ocupe de presentarlo.
struct StatisticsSection: View {
    let statistics: LibraryStatistics

    var body: some View {
        Section(header: Text("Estadísticas")) {
            Text("Total de libros: \(statistics.total)")
            ForEach(ReadingStatus.allCases, id: \.self) { status in
                Text("\(status.rawValue): \(statistics.count(for: status))")
            }
        }
    }
}

#Preview("Estadísticas") {
    List {
        StatisticsSection(statistics: LibraryStatistics(books: Book.samples))
    }
}
#endif
