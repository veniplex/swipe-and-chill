import Foundation
import Supabase

/// The Supabase project shared with the web app. Nil when none is configured:
/// the app then works without accounts, and rooms rely on polling.
nonisolated let supabase: SupabaseClient? = AppConfig.supabaseURL.map { url in
    SupabaseClient(
        supabaseURL: url,
        supabaseKey: AppConfig.supabaseKey,
        options: SupabaseClientOptions(
            auth: .init(redirectToURL: AppConfig.authCallback, flowType: .pkce, emitLocalSessionAsInitialSession: true)
        )
    )
}
