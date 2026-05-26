import Foundation
import Supabase

enum SupabaseConfig {
    static var client: SupabaseClient? {
        guard
            let urlString = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
            let anonKey = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String,
            !urlString.isPlaceholder,
            !anonKey.isPlaceholder,
            let url = URL(string: urlString)
        else {
            return nil
        }

        return SupabaseClient(supabaseURL: url, supabaseKey: anonKey)
    }
}

private extension String {
    var isPlaceholder: Bool {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || contains("YOUR_")
    }
}
