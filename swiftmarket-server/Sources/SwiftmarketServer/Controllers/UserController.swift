import Fluent
import Vapor

struct UserController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let users = routes.grouped("users")
        users.post(use: create)
        users.get(use: index)
        users.get(":id", use: show)
        users.get(":id", "listings", use: getUserListings)
    }

    @Sendable func create(req: Request) async throws -> Response {
        try CreateUserRequest.validate(content: req)
        let input = try req.content.decode(CreateUserRequest.self)
        let user = User(username: input.username, email: input.email)
        try await user.save(on: req.db)
        return try await UserResponse(user: user).encodeResponse(status: .created, for: req)
    }

    @Sendable func index(req: Request) async throws -> [UserResponse] {
        let users = try await User.query(on: req.db).all()
        return try users.map { try UserResponse(user: $0) }
    }

    @Sendable func show(req: Request) async throws -> UserResponse {
        guard let user = try await User.find(req.parameters.get("id"), on: req.db) else {
            throw Abort(.notFound)
        }
        return try UserResponse(user: user)
    }

    @Sendable func getUserListings(req: Request) async throws -> [ListingResponse] {
        guard let user = try await User.find(req.parameters.get("id"), on: req.db) else {
            throw Abort(.notFound)
        }
        let listings = try await user.$listings.query(on: req.db).with(\.$seller).all()
        return try listings.map { try ListingResponse(listing: $0) }
    }
}
