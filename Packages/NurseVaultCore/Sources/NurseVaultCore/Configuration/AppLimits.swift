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

    /// Maximum number of entries in the search cache. Eviction triggers when
    /// *either* this count or `maxSearchCacheBytes` is exceeded (see
    /// `evictOldestSearchEntries`).
    public static let maxSearchCacheEntries: Int = 200

    /// Maximum total size for the search cache in bytes. Kept modest on
    /// purpose: extracted text accumulates as PDFs are indexed, and phones
    /// jetsam well before hundreds of megabytes of resident strings.
    public static let maxSearchCacheBytes: Int = 100 * 1024 * 1024

    /// Maximum size (bytes) of a single watch reference resource file
    /// (`.index` or `.content`). Anything larger is treated as corrupt.
    public static let watchResourceSizeCap: Int = 50 * 1024 * 1024

    /// Maximum decompressed size (bytes) of a single watch reference entry.
    /// No legitimate monograph/article comes close to this.
    public static let maxEntryDecompressedBytes: Int = 10 * 1024 * 1024

    /// Maximum number of pages extracted from a bundled PDF book when
    /// building its on-device text cache. Reference books are indexed up to
    /// the cap; anything longer is truncated rather than risking minutes of
    /// extraction on first search.
    public static let maxBookPagesToExtract: Int = 3_000

    /// Total in-memory budget (bytes) for bundled-book page text — raw plus
    /// folded — managed as a byte-budgeted LRU. Over-budget entries evict
    /// least-recently-used books; a single book whose text exceeds the whole
    /// budget is still used for its query but never cached in memory.
    public static let maxBookTextCacheBytes: Int = 64 * 1024 * 1024
}