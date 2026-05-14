import Supabase
import Foundation

// La anon key es segura en código cliente — la seguridad real viene de las RLS policies.
// NUNCA pongas aquí la service_role key.
let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://wrpoiezmuiemhgkcqddz.supabase.co")!,
    supabaseKey: "sb_publishable_n9xt5aaEJCAbwAuIE-2eYg_PLw5L4Pj",
    options: SupabaseClientOptions(
        auth: .init(emitLocalSessionAsInitialSession: true)
    )
)
