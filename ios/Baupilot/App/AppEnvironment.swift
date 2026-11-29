import Foundation

/// The runtime mode of one launch. `resolve` is pure: it only reads what it is given.
enum AppEnvironment: Equatable {
    /// `MockRepository` plus `NoAppActions`; no store, no sync.
    case demo
    /// DEBUG only: in-memory store, demo auth, fake sources, offline gateway.
    case probe
    /// The real store and sync; `inMemory` keeps the store off disk.
    case live(inMemory: Bool)

    /// First match wins: XCTest host, `-BaupilotProbe`, `-BaupilotScreen`,
    /// `-BaupilotStore memory`, otherwise live. The debug argument literals exist
    /// only in DEBUG builds, so a Release binary is always live (outside XCTest).
    static func resolve(arguments: [String], environment: [String: String], isDebug: Bool) -> AppEnvironment {
        if environment["XCTestConfigurationFilePath"] != nil {
            return .demo
        }
        #if DEBUG
        if isDebug {
            if arguments.contains("-BaupilotProbe") {
                return .probe
            }
            if arguments.contains("-BaupilotScreen") {
                return .demo
            }
            if let flag = arguments.firstIndex(of: "-BaupilotStore"),
               arguments.indices.contains(flag + 1),
               arguments[flag + 1] == "memory" {
                return .live(inMemory: true)
            }
        }
        #endif
        return .live(inMemory: false)
    }
}
