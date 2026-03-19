import ArgumentParser
import Foundation

// On explique à ArgumentParser comment transformer du texte en UUID
extension UUID: ExpressibleByArgument {
    public init?(argument: String) {
        self.init(uuidString: argument)
    }
}

func handleAPIError(_ error: Error) {
    if let apiErr = error as? APIError {
        print(apiErr.message)
    } else {
        print("Error: \(error.localizedDescription)")
    }
}

func printSeparator() {
    print(String(repeating: "─", count: 65))
}
