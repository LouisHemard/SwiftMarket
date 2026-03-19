import Foundation

struct APIClient {
    let baseURL = "http://localhost:8080"
    private let session = URLSession.shared
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private func post<B: Encodable, T: Decodable>(_ path: String, body: B) async throws -> T {
        guard let url = URL(string: baseURL + path) else { throw APIError.serverError("Invalid URL") }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        return try await performRequest(request)
    }

    private func get<T: Decodable>(_ path: String) async throws -> T {
        guard let url = URL(string: baseURL + path) else { throw APIError.serverError("Invalid URL") }
        return try await performRequest(URLRequest(url: url))
    }

    private func performRequest<T: Decodable>(_ request: URLRequest) async throws -> T {
        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else { throw APIError.connectionFailed }
            
            if (200...299).contains(httpResponse.statusCode) {
                // Si la requête est DELETE (204 No Content), on ne décode rien
                if httpResponse.statusCode == 204 {
                    // C'est un peu un hack pour le générique, on retourne un objet vide
                    return try decoder.decode(T.self, from: "{}".data(using: .utf8)!)
                }
                return try decoder.decode(T.self, from: data)
            } else {
                let errorDetails = try? decoder.decode(ServerError.self, from: data)
                let reason = errorDetails?.reason ?? "Unknown error"
                switch httpResponse.statusCode {
                case 404: throw APIError.notFound(reason)
                case 409: throw APIError.conflict(reason)
                case 422: throw APIError.validationFailed(reason)
                default: throw APIError.serverError(reason)
                }
            }
        } catch let error as APIError { throw error }
        catch { throw APIError.connectionFailed }
    }

    // --- Endpoints ---
    func createUser(_ body: CreateUserRequest) async throws -> UserResponse { try await post("/users", body: body) }
    func getUsers() async throws -> [UserResponse] { try await get("/users") }
    func getUser(id: UUID) async throws -> UserResponse { try await get("/users/\(id.uuidString)") }
    func getUserListings(userID: UUID) async throws -> [ListingResponse] { try await get("/users/\(userID.uuidString)/listings") }
    func createListing(_ body: CreateListingRequest) async throws -> ListingResponse { try await post("/listings", body: body) }
    func getListings(page: Int, category: String?, query: String?) async throws -> PagedListingResponse {
        var path = "/listings?page=\(page)"
        if let cat = category { path += "&category=\(cat)" }
        if let q = query?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) { path += "&q=\(q)" }
        return try await get(path)
    }
    func getListing(id: UUID) async throws -> ListingResponse { try await get("/listings/\(id.uuidString)") }
    
    // DELETE est spécial car il ne retourne rien
    func deleteListing(id: UUID) async throws {
        guard let url = URL(string: baseURL + "/listings/\(id.uuidString)") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        do {
            let (_, response) = try await session.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 404 { throw APIError.notFound("Listing not found.") }
            }
        } catch let error as APIError { throw error }
        catch { throw APIError.connectionFailed }
    }
}
