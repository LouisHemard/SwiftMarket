import Fluent
import Vapor

struct ListingController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let listings = routes.grouped("listings")
        listings.get(use: index)
        listings.post(use: create)
        listings.get(":id", use: show)
        listings.delete(":id", use: delete)
    }

    @Sendable func index(req: Request) async throws -> PagedListingResponse {
        let page = req.query[Int.self, at: "page"] ?? 1
        let per = min(req.query[Int.self, at: "per"] ?? 10, 20)
        let category = req.query[String.self, at: "category"]
        let queryStr = req.query[String.self, at: "q"]

        let query = Listing.query(on: req.db).with(\.$seller)
        
        if let cat = category { query.filter(\.$category == cat) }
        if let q = queryStr { query.filter(\.$title ~~ q) }

        let count = try await query.count()
        let listings = try await query
            .range((page - 1) * per..<(page * per))
            .all()

        let responses = try listings.map { try ListingResponse(listing: $0) }
        return PagedListingResponse(
            items: responses,
            page: page,
            totalPages: Int(ceil(Double(count) / Double(per))),
            totalCount: count
        )
    }

    @Sendable func create(req: Request) async throws -> Response {
        try CreateListingRequest.validate(content: req)
        let input = try req.content.decode(CreateListingRequest.self)
        let listing = Listing(title: input.title, description: input.description, price: input.price, category: input.category, sellerID: input.sellerID)
        try await listing.save(on: req.db)
        
        try await listing.$seller.load(on: req.db)
        return try await ListingResponse(listing: listing).encodeResponse(status: .created, for: req)
    }

    @Sendable func show(req: Request) async throws -> ListingResponse {
        guard let listing = try await Listing.query(on: req.db).with(\.$seller).filter(\.$id == req.parameters.get("id")!).first() else {
            throw Abort(.notFound)
        }
        return try ListingResponse(listing: listing)
    }

    @Sendable func delete(req: Request) async throws -> HTTPStatus {
        guard let listing = try await Listing.find(req.parameters.get("id"), on: req.db) else {
            throw Abort(.notFound)
        }
        try await listing.delete(on: req.db)
        return .noContent
    }
}
