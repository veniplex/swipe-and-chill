import Foundation
import Supabase

/// Reads and writes the account tables. Row level security limits every
/// query to the signed-in user.
nonisolated struct SupabaseLibrary: LibraryRemote {
    let client: SupabaseClient

    private struct ProfileRow: Codable { let username: String?; let last_preferences: Preferences? }
    private struct PreferencesPatch: Encodable { let last_preferences: Preferences }
    private struct NamePatch: Encodable { let username: String }
    private struct ProviderID: Decodable { let provider_id: Int }

    private struct ProviderRow: Encodable {
        let user_id: UUID
        let provider_id: Int
        var region = "DE"
    }

    private struct MatchRow: Codable {
        var owner_id: UUID?
        let round_id: String
        let session_type: MatchRecord.Source
        let kind: MatchKind
        let items: [ResultCard]
        let created_at: Date

        init(_ match: MatchRecord, owner: UUID) {
            owner_id = owner
            round_id = match.roundID
            session_type = match.source
            kind = match.kind
            items = match.items
            created_at = match.createdAt
        }

        var record: MatchRecord {
            MatchRecord(roundID: round_id, source: session_type, kind: kind, items: items, createdAt: created_at)
        }
    }

    private struct HiddenRow: Codable {
        var user_id: UUID?
        let tmdb_id: Int
        let media_type: MediaType
        let title: String
        let poster_url: URL?
        var expires_at: Date?

        init(_ title: HiddenTitle, user: UUID) {
            user_id = user
            tmdb_id = title.tmdbID
            media_type = title.mediaType
            self.title = title.title
            poster_url = title.posterUrl
            expires_at = title.expiresAt
        }

        var record: HiddenTitle {
            HiddenTitle(tmdbID: tmdb_id, mediaType: media_type, title: title, posterUrl: poster_url, expiresAt: expires_at)
        }
    }

    private func table(seen: Bool) -> String { seen ? "hidden_items" : "temporary_hidden_items" }

    func merge(_ guest: LibrarySnapshot, into user: UUID) async throws {
        if !guest.matches.isEmpty {
            try await client.from("matches")
                .upsert(guest.matches.map { MatchRow($0, owner: user) }, onConflict: "owner_id,round_id", ignoreDuplicates: true)
                .execute()
        }
        for seen in [true, false] {
            let rows = guest.hidden.filter { $0.isSeen == seen && $0.isActive }.map { HiddenRow($0, user: user) }
            if !rows.isEmpty {
                try await client.from(table(seen: seen)).upsert(rows, ignoreDuplicates: true).execute()
            }
        }
        if !guest.providers.isEmpty {
            try await client.from("user_streaming_providers")
                .upsert(guest.providers.map { ProviderRow(user_id: user, provider_id: $0) }, ignoreDuplicates: true)
                .execute()
        }
        if let preferences = guest.preferences {
            try await client.from("profiles").update(PreferencesPatch(last_preferences: preferences))
                .eq("id", value: user).is("last_preferences", value: nil)
                .execute()
        }
    }

    func load(for user: UUID) async throws -> LibrarySnapshot {
        async let profiles: [ProfileRow] = client.from("profiles")
            .select("username, last_preferences").eq("id", value: user).execute().value
        async let matches: [MatchRow] = client.from("matches")
            .select("round_id, session_type, kind, items, created_at").order("created_at", ascending: false).execute().value
        async let seen: [HiddenRow] = client.from("hidden_items")
            .select("tmdb_id, media_type, title, poster_url").order("created_at", ascending: false).execute().value
        async let skipped: [HiddenRow] = client.from("temporary_hidden_items")
            .select("tmdb_id, media_type, title, poster_url, expires_at").execute().value
        async let providers: [ProviderID] = client.from("user_streaming_providers").select("provider_id").execute().value

        let profile = try await profiles.first
        return LibrarySnapshot(
            ownerID: user,
            name: profile?.username ?? "",
            matches: try await matches.map(\.record),
            hidden: try await (seen + skipped).map(\.record),
            providers: try await providers.map(\.provider_id),
            preferences: profile?.last_preferences
        )
    }

    func apply(_ change: LibraryChange, for user: UUID) async throws {
        switch change {
        case .addMatch(let match):
            try await client.from("matches")
                .upsert(MatchRow(match, owner: user), onConflict: "owner_id,round_id", ignoreDuplicates: true).execute()
        case .removeMatch(let roundID):
            try await client.from("matches").delete().eq("owner_id", value: user).eq("round_id", value: roundID).execute()
        case .hide(let title):
            try await client.from(table(seen: title.isSeen)).upsert(HiddenRow(title, user: user)).execute()
        case .unhide(let title):
            try await client.from(table(seen: title.isSeen)).delete()
                .eq("user_id", value: user).eq("tmdb_id", value: title.tmdbID).eq("media_type", value: title.mediaType.rawValue)
                .execute()
        case .clearHidden(let seen):
            try await client.from(table(seen: seen)).delete().eq("user_id", value: user).execute()
        case .provider(let id, let selected):
            let providers = client.from("user_streaming_providers")
            if selected {
                try await providers.upsert(ProviderRow(user_id: user, provider_id: id)).execute()
            } else {
                try await providers.delete().eq("user_id", value: user).eq("provider_id", value: id).execute()
            }
        case .preferences(let preferences):
            try await client.from("profiles").update(PreferencesPatch(last_preferences: preferences)).eq("id", value: user).execute()
        case .name(let name):
            try await client.from("profiles").update(NamePatch(username: name)).eq("id", value: user).execute()
        }
    }
}
