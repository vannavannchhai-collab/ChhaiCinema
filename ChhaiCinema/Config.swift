import Foundation

enum AppConfig {
    // 1. Replace with your Supabase Project URL (e.g. "https://xyzcompany.supabase.co")
    static let supabaseURL = "https://bhdskpjasufunxdzslhp.supabase.co"

    // 2. Replace with your Supabase Anon Public Key
    static let supabaseAnonKey = "sb_publishable_Lq2AcVr-BwyTdGB9aJZPeg_NXEuWO-H"

    // 3. Admin PIN for uploading & deleting movies (change this to your secret PIN)
    static let adminPIN = "Vannchhai@$1"

    // Storage bucket names in Supabase
    static let videosBucket = "videos"
    static let postersBucket = "posters"
}
