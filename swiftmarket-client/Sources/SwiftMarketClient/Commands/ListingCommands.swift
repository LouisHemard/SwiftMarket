import ArgumentParser
import Foundation

struct ListingsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "listings", abstract: "List all listings")
    @Option(name: .shortAndLong) var page: Int = 1
    @Option(name: .shortAndLong) var category: String?
    @Option(name: .shortAndLong) var query: String?

    func run() async throws {
        let api = APIClient()
        do {
            let res = try await api.getListings(page: page, category: category, query: query)
            if res.items.isEmpty { print("No listings found."); return }
            print("\nListings (page \(res.page)/\(res.totalPages) — \(res.totalCount) results)")
            printSeparator()
            print(String(format: "%-38s %-18s %-10s %-12s %-12s", "ID", "Title", "Price", "Category", "Seller"))
            for l in res.items {
                print(String(format: "%-38s %-18s %.2f€    %-12s %-12s", l.id.uuidString, String(l.title.prefix(17)), l.price, l.category, l.seller.username))
            }
            if res.page < res.totalPages { printSeparator(); print("Next page: swiftmarket listings --page \(res.page + 1)") }
        } catch { handleAPIError(error); throw ExitCode.failure }
    }
}

struct PostCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "post", abstract: "Create a listing")
    @Option var title: String
    @Option var desc: String
    @Option var price: Double
    @Option var category: String
    @Option var seller: UUID

    func run() async throws {
        let api = APIClient()
        do {
            let l = try await api.createListing(CreateListingRequest(title: title, description: desc, price: price, category: category, sellerID: seller))
            print("\nListing created successfully.\nID:          \(l.id)\nTitle:       \(l.title)\nPrice:       \(l.price)€\nCategory:    \(l.category)")
        } catch { handleAPIError(error); throw ExitCode.failure }
    }
}

struct DeleteCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "delete", abstract: "Delete a listing")
    @Argument var id: UUID
    func run() async throws {
        let api = APIClient()
        do {
            let listing = try await api.getListing(id: id) // Pour avoir le titre avant de supprimer
            try await api.deleteListing(id: id)
            print("\nListing \"\(listing.title)\" deleted.")
        } catch { handleAPIError(error); throw ExitCode.failure }
    }
}

struct ListingCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "listing", abstract: "View listing detail")
    @Argument var id: UUID
    func run() async throws {
        let api = APIClient()
        do {
            let l = try await api.getListing(id: id)
            print("\n\(l.title)\n" + String(repeating: "─", count: 41))
            print("Price:       \(l.price)€\nCategory:    \(l.category)\nDescription: \(l.description)")
            print("Seller:      \(l.seller.username) (\(l.seller.email))")
            if let date = l.createdAt { print("Posted:      \(date.formatted(date: .numeric, time: .omitted))") }
        } catch { handleAPIError(error); throw ExitCode.failure }
    }
}
