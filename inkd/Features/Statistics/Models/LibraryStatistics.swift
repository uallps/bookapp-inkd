#if Estadisticas
/// F5: recuento de una biblioteca por estado de lectura. Es un valor calculado a
/// partir de los libros actuales: no se guarda, así no puede quedar desincronizado.
struct LibraryStatistics: Equatable {
    /// El número total de libros de la biblioteca.
    let total: Int
    private let counts: [ReadingStatus: Int]

    init(books: [Book]) {
        total = books.count
        // Todos los estados empiezan a cero: también se muestran los que no tienen libros.
        var counts = Dictionary(
            uniqueKeysWithValues: ReadingStatus.allCases.map { ($0, 0) }
        )
        for book in books {
            counts[book.status, default: 0] += 1
        }
        self.counts = counts
    }

    /// Cuántos libros hay en ese estado de lectura.
    func count(for status: ReadingStatus) -> Int {
        counts[status, default: 0]
    }
}
#endif
