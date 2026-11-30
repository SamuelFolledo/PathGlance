import Foundation
import os

/// Where the app and the widgets note what went wrong, for Console and sysdiagnose.
/// Nothing here leaves the phone.
enum Log {
    static let feed = Logger(subsystem: "com.samuelfolledo.PathGlance", category: "feed")
    static let schedule = Logger(subsystem: "com.samuelfolledo.PathGlance", category: "schedule")
    static let store = Logger(subsystem: "com.samuelfolledo.PathGlance", category: "store")
}
