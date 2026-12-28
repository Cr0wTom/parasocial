import Foundation
import SQLite3

public struct LocalFact: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let createdAt: String
    public let fact: String
    public let entity: String
    public let category: String
    public let importance: Int
    public let synced: Bool

    public init(
        id: String = UUID().uuidString,
        createdAt: String = ISO8601DateFormatter().string(from: Date()),
        fact: String,
        entity: String = "",
        category: String = "observation",
        importance: Int = 1,
        synced: Bool = false
    ) {
        self.id = id
        self.createdAt = createdAt
        self.fact = fact
        self.entity = entity
        self.category = category
        self.importance = importance
        self.synced = synced
    }
}

public final class LocalMemoryStore: @unchecked Sendable {
    private var db: OpaquePointer?
    private let queue = DispatchQueue(label: "com.parasocial.localmemory")
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    public init(dbURL: URL? = nil) throws {
        let targetURL = dbURL ?? Self.defaultDBURL()
        let parent = targetURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        var handle: OpaquePointer?
        if sqlite3_open(targetURL.path, &handle) != SQLITE_OK {
            let msg = handle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "sqlite3_open failed"
            if let handle { sqlite3_close(handle) }
            throw NSError(domain: "LocalMemoryStore", code: 1, userInfo: [NSLocalizedDescriptionKey: msg])
        }
        self.db = handle
        try createTables()
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    public static func defaultDBURL() -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support.appendingPathComponent("Parasocial", isDirectory: true)
            .appendingPathComponent("parasocial_local.sqlite")
    }

    private func createTables() throws {
        let sql = """
        CREATE TABLE IF NOT EXISTS local_messages (
            id TEXT PRIMARY KEY,
            created_at TEXT NOT NULL,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            tier INTEGER NOT NULL,
            trigger_reason TEXT NOT NULL,
            unread INTEGER NOT NULL,
            synced INTEGER NOT NULL DEFAULT 0
        );
        CREATE TABLE IF NOT EXISTS local_facts (
            id TEXT PRIMARY KEY,
            created_at TEXT NOT NULL,
            fact TEXT NOT NULL,
            entity TEXT NOT NULL,
            category TEXT NOT NULL,
            importance INTEGER NOT NULL,
            superseded_by TEXT,
            synced INTEGER NOT NULL DEFAULT 0
        );
        """
        try execute(sql)
    }

    private func execute(_ sql: String) throws {
        var errMsg: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &errMsg) != SQLITE_OK {
            let msg = errMsg.map { String(cString: $0) } ?? "SQLite error"
            sqlite3_free(errMsg)
            throw NSError(domain: "LocalMemoryStore", code: 2, userInfo: [NSLocalizedDescriptionKey: msg])
        }
    }

    public func saveMessage(_ msg: FeedMessage, synced: Bool = false) {
        queue.sync {
            let sql = """
            INSERT OR REPLACE INTO local_messages
            (id, created_at, role, content, tier, trigger_reason, unread, synced)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?);
            """
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, msg.id, -1, Self.transient)
            sqlite3_bind_text(stmt, 2, msg.createdAt, -1, Self.transient)
            sqlite3_bind_text(stmt, 3, msg.role, -1, Self.transient)
            sqlite3_bind_text(stmt, 4, msg.content, -1, Self.transient)
            sqlite3_bind_int(stmt, 5, Int32(msg.tier))
            sqlite3_bind_text(stmt, 6, msg.triggerReason, -1, Self.transient)
            sqlite3_bind_int(stmt, 7, msg.unread ? 1 : 0)
            sqlite3_bind_int(stmt, 8, synced ? 1 : 0)
            sqlite3_step(stmt)
        }
    }

    public func loadMessages(limit: Int = 50) -> [FeedMessage] {
        queue.sync {
            var items: [FeedMessage] = []
            let sql = """
            SELECT id, created_at, role, content, tier, trigger_reason, unread
            FROM local_messages
            ORDER BY created_at DESC
            LIMIT ?;
            """
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return items }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_int(stmt, 1, Int32(limit))
            while sqlite3_step(stmt) == SQLITE_ROW {
                let id = String(cString: sqlite3_column_text(stmt, 0))
                let createdAt = String(cString: sqlite3_column_text(stmt, 1))
                let role = String(cString: sqlite3_column_text(stmt, 2))
                let content = String(cString: sqlite3_column_text(stmt, 3))
                let tier = Int(sqlite3_column_int(stmt, 4))
                let reason = String(cString: sqlite3_column_text(stmt, 5))
                let unread = sqlite3_column_int(stmt, 6) != 0
                items.append(
                    FeedMessage(
                        id: id,
                        createdAt: createdAt,
                        role: role,
                        content: content,
                        tier: tier,
                        triggerReason: reason,
                        unread: unread
                    )
                )
            }
            return items
        }
    }

    public func addFact(_ fact: LocalFact) {
        queue.sync {
            let sql = """
            INSERT OR REPLACE INTO local_facts
            (id, created_at, fact, entity, category, importance, superseded_by, synced)
            VALUES (?, ?, ?, ?, ?, ?, NULL, ?);
            """
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, fact.id, -1, Self.transient)
            sqlite3_bind_text(stmt, 2, fact.createdAt, -1, Self.transient)
            sqlite3_bind_text(stmt, 3, fact.fact, -1, Self.transient)
            sqlite3_bind_text(stmt, 4, fact.entity, -1, Self.transient)
            sqlite3_bind_text(stmt, 5, fact.category, -1, Self.transient)
            sqlite3_bind_int(stmt, 6, Int32(fact.importance))
            sqlite3_bind_int(stmt, 7, fact.synced ? 1 : 0)
            sqlite3_step(stmt)
        }
    }

    public func listFacts(limit: Int = 25) -> [LocalFact] {
        queue.sync {
            var items: [LocalFact] = []
            let sql = """
            SELECT id, created_at, fact, entity, category, importance, synced
            FROM local_facts
            WHERE superseded_by IS NULL
            ORDER BY created_at DESC
            LIMIT ?;
            """
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return items }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_int(stmt, 1, Int32(limit))
            while sqlite3_step(stmt) == SQLITE_ROW {
                items.append(
                    LocalFact(
                        id: String(cString: sqlite3_column_text(stmt, 0)),
                        createdAt: String(cString: sqlite3_column_text(stmt, 1)),
                        fact: String(cString: sqlite3_column_text(stmt, 2)),
                        entity: String(cString: sqlite3_column_text(stmt, 3)),
                        category: String(cString: sqlite3_column_text(stmt, 4)),
                        importance: Int(sqlite3_column_int(stmt, 5)),
                        synced: sqlite3_column_int(stmt, 6) != 0
                    )
                )
            }
            return items
        }
    }

    public func deleteFact(id: String) {
        queue.sync {
            let sql = "DELETE FROM local_facts WHERE id = ?;"
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, id, -1, Self.transient)
            sqlite3_step(stmt)
        }
    }

    /// Lightweight deterministic on-device fact extraction for standalone zero-backend parity.
    @discardableResult
    public func extractAndStoreFacts(from text: String) -> [LocalFact] {
        let lower = text.lowercased()
        let cues: [(prefix: String, category: String, entity: String, importance: Int)] = [
            ("i prefer", "preference", "user", 2),
            ("i like", "preference", "user", 2),
            ("i hate", "preference", "user", 2),
            ("allergic to", "health", "user", 3),
            ("remember ", "reminder", "note", 2),
            ("my ", "personal", "profile", 2),
            ("meeting ", "event", "schedule", 2)
        ]
        var extracted: [LocalFact] = []
        for cue in cues where lower.contains(cue.prefix) {
            let fact = LocalFact(
                fact: text.trimmingCharacters(in: .whitespacesAndNewlines),
                entity: cue.entity,
                category: cue.category,
                importance: cue.importance
            )
            addFact(fact)
            extracted.append(fact)
            break
        }
        return extracted
    }

    public func livingProfileSummary(maxFacts: Int = 8) -> String {
        let facts = listFacts(limit: maxFacts)
        guard !facts.isEmpty else { return "" }
        return facts.map { "- [\($0.category)] \($0.fact)" }.joined(separator: "\n")
    }
}
