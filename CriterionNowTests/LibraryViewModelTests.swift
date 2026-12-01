import XCTest
@testable import Criterion_Now

@MainActor
private final class StubLibraryService: CriterionLibraryService {
    var myListError: Error?
    var collectionFetches = 0

    override func fetchMyList() async throws -> [LibraryMovie] {
        if let myListError { throw myListError }
        return []
    }

    override func fetchCollectionFilms(url: URL) async throws -> (description: String, films: [LibraryMovie]) {
        collectionFetches += 1
        return ("", [])
    }
}

@MainActor
final class LibraryViewModelTests: XCTestCase {
    private func makeStore() -> LocalStore {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        return LocalStore(directory: dir)
    }

    private func item(_ slug: String, _ type: LibraryItemType) -> LibraryMovie {
        LibraryMovie(
            id: slug,
            title: slug,
            slug: slug,
            criterionURL: URL(string: "https://www.criterionchannel.com/collections/abc123/\(slug)")!,
            imageURL: nil,
            itemType: type
        )
    }

    func testSignedOutRefreshKeepsSavedRowsAndSaysWhy() async {
        let service = StubLibraryService()
        service.myListError = CriterionError.signedOut
        let viewModel = LibraryViewModel(libraryService: service, store: makeStore())
        let saved = item("seven-samurai", .movie)
        viewModel.movies = [saved]

        await viewModel.refreshLibrary()

        XCTAssertEqual(viewModel.movies, [saved])
        XCTAssertEqual(viewModel.errorMessage, CriterionError.signedOut.errorDescription)
        XCTAssertFalse(viewModel.isLoading)
    }

    func testAnEmptyLibraryShowsTheRefreshErrorInsteadOfNoFilms() {
        let message = CriterionError.signedOut.errorDescription
        XCTAssertEqual(InlineLibraryView.emptyStateLines(error: message).detail, message)
        XCTAssertEqual(InlineLibraryView.emptyStateLines(error: nil).title, "No films in your list")
    }

    func testACollectionCachedEmptyIsFetchedAgain() async {
        let store = makeStore()
        let collection = item("directed-by-agnes-varda", .collection)
        await store.saveCollection(slug: collection.slug, description: "", films: [])
        let service = StubLibraryService()
        let viewModel = LibraryViewModel(libraryService: service, store: store)
        var loadedEmpty = collection
        loadedEmpty.isCollectionLoaded = true
        viewModel.movies = [loadedEmpty]

        await viewModel.loadCollection(collection)

        XCTAssertEqual(service.collectionFetches, 1)
    }
}
