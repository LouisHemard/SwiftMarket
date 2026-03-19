import ArgumentParser
import Foundation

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
