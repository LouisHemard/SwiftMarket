import ArgumentParser
import Foundation

struct CreateUserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "create-user", abstract: "Create a new user")
    @Option(name: .shortAndLong) var username: String
    @Option(name: .shortAndLong) var email: String

    func run() async throws {
        let api = APIClient()
        do {
            let user = try await api.createUser(CreateUserRequest(username: username, email: email))
            print("\nUser created successfully.")
            print("ID:       \(user.id)")
            print("Username: \(user.username)")
            print("Email:    \(user.email)")
        } catch { handleAPIError(error); throw ExitCode.failure }
    }
}

struct UsersCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "users", abstract: "List all users")
    func run() async throws {
        let api = APIClient()
        do {
            let users = try await api.getUsers()
            print("\nUsers (\(users.count))")
            printSeparator()
            print(String(format: "%-38s %-12s %-20s", "ID", "Username", "Email"))
            for u in users { print(String(format: "%-38s %-12s %-20s", u.id.uuidString, u.username, u.email)) }
        } catch { handleAPIError(error); throw ExitCode.failure }
    }
}

struct UserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "user", abstract: "View user profile")
    @Argument var id: UUID
    func run() async throws {
        let api = APIClient()
        do {
            let user = try await api.getUser(id: id)
            print("\n\(user.username)")
            print("Email:        \(user.email)")
            if let date = user.createdAt { print("Member since: \(date.formatted(date: .numeric, time: .omitted))") }
        } catch { handleAPIError(error); throw ExitCode.failure }
    }
}

struct UserListingsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "user-listings", abstract: "Listings by user")
    @Argument var userID: UUID
    func run() async throws {
        let api = APIClient()
        do {
            let user = try await api.getUser(id: userID)
            let items = try await api.getUserListings(userID: userID)
            print("\nListings by \(user.username) (\(items.count))")
            printSeparator()
            print(String(format: "%-38s %-18s %-10s %-12s", "ID", "Title", "Price", "Category"))
            for l in items {
                print(String(format: "%-38s %-18s %.2f€    %-12s", l.id.uuidString, String(l.title.prefix(17)), l.price, l.category))
            }
        } catch { handleAPIError(error); throw ExitCode.failure }
    }
}
