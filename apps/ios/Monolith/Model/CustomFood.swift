import Foundation
import SwiftData

/// N1: User-created custom food persisted locally in SwiftData and synced to `public.custom_foods`.
@Model
final class CustomFood {
    var clientId: String = UUID().uuidString.lowercased()
    var name: String = ""
    var servingLabel: String = "100 g"
    var servingGrams: Double = 100
    var kcal: Int = 0
    var proteinG: Double = 0
    var carbsG: Double = 0
    var fatG: Double = 0
    var updatedAt: Date = Date.now

    init(
        clientId: String = UUID().uuidString.lowercased(),
        name: String,
        servingLabel: String,
        servingGrams: Double = 100,
        kcal: Int,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        updatedAt: Date = .now
    ) {
        self.clientId = clientId
        self.name = name
        self.servingLabel = servingLabel.isEmpty ? "100 g" : servingLabel
        self.servingGrams = max(1, servingGrams)
        self.kcal = max(0, kcal)
        self.proteinG = max(0, proteinG)
        self.carbsG = max(0, carbsG)
        self.fatG = max(0, fatG)
        self.updatedAt = updatedAt
    }

    var asFoodItem: FoodItem {
        FoodItem(
            id: "custom:\(clientId)",
            name: name,
            servingLabel: servingLabel,
            kcal: kcal,
            proteinG: proteinG,
            carbsG: carbsG,
            fatG: fatG,
            category: "Custom"
        )
    }
}

/// Best-effort local-first sync of `CustomFood` rows with Supabase PostgREST (`public.custom_foods`).
enum CustomFoodSync {
    struct Payload: Codable, Sendable {
        let client_id: String
        let name: String
        let serving_label: String
        let serving_grams: Double
        let kcal: Int
        let protein_g: Double
        let carbs_g: Double
        let fat_g: Double
        let updated_at: String

        @MainActor
        init(from food: CustomFood) {
            self.client_id = food.clientId
            self.name = food.name
            self.serving_label = food.servingLabel
            self.serving_grams = food.servingGrams
            self.kcal = food.kcal
            self.protein_g = food.proteinG
            self.carbs_g = food.carbsG
            self.fat_g = food.fatG
            self.updated_at = ISO8601DateFormatter().string(from: food.updatedAt)
        }
    }

    private static func supabaseCredentials() -> (url: URL, anonKey: String, token: String)? {
        guard let info = Bundle.main.infoDictionary,
              let rawURL = info["SUPABASE_URL"] as? String,
              let anonKey = info["SUPABASE_ANON_KEY"] as? String,
              !rawURL.contains("your-project-ref"),
              let url = URL(string: rawURL),
              let token = AiAuthToken.loadAccessToken(), !token.isEmpty else {
            return nil
        }
        return (url, anonKey, token)
    }

    static func push(_ payload: Payload) async {
        guard let creds = supabaseCredentials() else { return }
        var req = URLRequest(url: creds.url.appendingPathComponent("rest/v1/custom_foods"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(creds.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(creds.token)", forHTTPHeaderField: "Authorization")
        req.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        req.httpBody = try? JSONEncoder().encode([payload])
        _ = try? await URLSession.shared.data(for: req)
    }

    @MainActor
    static func pull(into context: ModelContext) async {
        guard let creds = supabaseCredentials() else { return }
        var req = URLRequest(url: creds.url.appendingPathComponent("rest/v1/custom_foods"))
        req.httpMethod = "GET"
        req.setValue(creds.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(creds.token)", forHTTPHeaderField: "Authorization")
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let rows = try? JSONDecoder().decode([Payload].self, from: data) else { return }

        let existing = (try? context.fetch(FetchDescriptor<CustomFood>())) ?? []
        let byId = Dictionary(uniqueKeysWithValues: existing.map { ($0.clientId, $0) })
        let iso = ISO8601DateFormatter()
        for row in rows {
            let remoteDate = iso.date(from: row.updated_at) ?? .distantPast
            if let local = byId[row.client_id] {
                if remoteDate > local.updatedAt {
                    local.name = row.name
                    local.servingLabel = row.serving_label
                    local.servingGrams = row.serving_grams
                    local.kcal = row.kcal
                    local.proteinG = row.protein_g
                    local.carbsG = row.carbs_g
                    local.fatG = row.fat_g
                    local.updatedAt = remoteDate
                }
            } else {
                context.insert(CustomFood(
                    clientId: row.client_id, name: row.name, servingLabel: row.serving_label,
                    servingGrams: row.serving_grams, kcal: row.kcal, proteinG: row.protein_g,
                    carbsG: row.carbs_g, fatG: row.fat_g, updatedAt: remoteDate
                ))
            }
        }
        try? context.save()
    }
}
