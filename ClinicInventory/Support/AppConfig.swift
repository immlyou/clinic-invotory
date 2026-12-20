import Foundation

enum AppConfig {
    static let defaultSupabaseURL = "https://oybkjihstdbuqiixgtea.supabase.co"
    static let defaultPublishableKey = "sb_publishable_jBBHaRRgK-mrysN1WXnz1Q_GdmXMUyV"
    static let schema = "inventory"
    static let photoBucket = "inventory-photos"

    static let supabaseURLKey = "supabaseURLOverride"
    static let supabaseKeyKey = "supabaseKeyOverride"
    static let selectedClinicIDKey = "selectedClinicID"
    static let operatorNameKey = "defaultOperatorName"

    static var supabaseURL: String {
        let override = UserDefaults.standard.string(forKey: supabaseURLKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return override.isEmpty ? defaultSupabaseURL : override.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    static var publishableKey: String {
        let override = UserDefaults.standard.string(forKey: supabaseKeyKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return override.isEmpty ? defaultPublishableKey : override
    }

    static func resetConnectionOverrides() {
        UserDefaults.standard.removeObject(forKey: supabaseURLKey)
        UserDefaults.standard.removeObject(forKey: supabaseKeyKey)
    }
}
