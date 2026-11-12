import Foundation

/// Application-wide limits and configuration constants.
public enum AppLimits {
    /// Maximum file size allowed for import (48 MB).
    public static let maxFileSize: Int = 48 * 1024 * 1024

    /// Number of parallel workers for content scanning operations.
    public static let scanWorkers: Int = 4

    /// Maximum entries to keep in the content cache.
    public static let contentCacheLimit: Int = 100

    /// Minimum query length required for content search (characters).
    public static let minContentSearchLength: Int = 2

    /// Timeout for dropped-item provider loading (seconds). A provider that
    /// never callbacks can neither hang the drop nor freeze the UI.
    public static let providerTimeout: TimeInterval = 5

    /// Maximum number of entries in the search cache.
    public static let maxSearchCacheEntries: Int = 200

    /// Maximum total size for search cache in bytes (~500 MB).
    public static let maxSearchCacheBytes: Int = 500 * 1024 * 1024
}
