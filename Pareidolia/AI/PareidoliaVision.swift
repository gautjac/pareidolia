import Foundation
import CoreGraphics

// MARK: - The find

/// A single creature Claude spotted hiding in a texture. Coordinates are normalized 0–1
/// in image space (origin top-left), so they survive any later scaling of the photo.
struct Spotting: Identifiable, Codable, Equatable {
    var id = UUID()
    /// A whimsical name, FR-first: "Le Vieux Grognon dans le nuage".
    var name: String
    /// A one-line character/personality sketch.
    var personality: String
    /// Approximate normalized bounding region of where the creature is in the image.
    var box: NormalizedRect

    enum CodingKeys: String, CodingKey { case name, personality, box }
}

/// A normalized rectangle (0–1 on both axes, origin top-left). Approximate by nature —
/// pareidolia is a guess about a smudge, not object detection.
struct NormalizedRect: Codable, Equatable {
    var x: Double
    var y: Double
    var w: Double
    var h: Double

    /// Clamp to the unit square and guarantee a minimum visible size, so a sloppy box
    /// from the model still draws something tappable.
    var clamped: NormalizedRect {
        let cw = min(max(w, 0.04), 1)
        let ch = min(max(h, 0.04), 1)
        let cx = min(max(x, 0), 1 - cw)
        let cy = min(max(y, 0), 1 - ch)
        return NormalizedRect(x: cx, y: cy, w: cw, h: ch)
    }

    /// Project into a concrete pixel/point rect for a given canvas size.
    func rect(in size: CGSize) -> CGRect {
        let c = clamped
        return CGRect(x: c.x * size.width,
                      y: c.y * size.height,
                      width: c.w * size.width,
                      height: c.h * size.height)
    }
}

// MARK: - Errors

enum VisionError: LocalizedError {
    case missingKey
    case badImage
    case http(status: Int, message: String)
    case noToolUse
    case decoding(String)
    case transport(String)

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "Aucune clé API. Ajoute-la dans les Réglages pour réveiller le regard."
        case .badImage:
            return "Cette image n'a pas pu être préparée — réessaie avec une autre."
        case .http(let status, let message):
            return "Erreur \(status) : \(message)"
        case .noToolUse:
            return "Le regard n'a rien renvoyé de lisible. Réessaie."
        case .decoding(let detail):
            return "Lecture impossible : \(detail)"
        case .transport(let detail):
            return "Réseau : \(detail)"
        }
    }
}

// MARK: - Client

/// Calls Anthropic's Messages API directly over HTTPS (Swift has no official SDK), sending
/// a base64 JPEG of whatever texture the user pointed at. A forced `tool_use` makes
/// `claude-opus-4-8` return STRICT structured JSON — an array of named creatures with
/// normalized bounding boxes — instead of prose. The system prompt keeps it playful but
/// grounded: only call out shapes genuinely suggested by the texture, and return an empty
/// list rather than inventing creatures that aren't there.
///
/// `Sendable` + `async` so the UI can await a reading without blocking the camera.
struct PareidoliaVision: Sendable {
    private let model = "claude-opus-4-8"
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let anthropicVersion = "2023-06-01"

    /// Look at a JPEG and return the creatures hiding in it (possibly none).
    /// - Parameter jpeg: a JPEG-encoded image (the app downsizes before calling).
    func spot(jpeg: Data, lang: AppLang) async throws -> [Spotting] {
        guard !jpeg.isEmpty else { throw VisionError.badImage }
        guard let key = Keychain.apiKey(), !key.isEmpty else { throw VisionError.missingKey }

        let base64 = jpeg.base64EncodedString()

        let schema: [String: Any] = [
            "type": "object",
            "additionalProperties": false,
            "properties": [
                "creatures": [
                    "type": "array",
                    "description": "The faces and creatures hiding in this texture. Empty if the texture genuinely suggests nothing.",
                    "items": [
                        "type": "object",
                        "additionalProperties": false,
                        "properties": [
                            "name": [
                                "type": "string",
                                "description": "A whimsical proper name for the creature, like a museum label: 'Le Vieux Grognon dans le nuage', 'La Sentinelle de l'écorce'. Evocative, never generic.",
                            ],
                            "personality": [
                                "type": "string",
                                "description": "One vivid sentence giving the creature a character or mood — who it is, what it seems to be doing or feeling.",
                            ],
                            "box": [
                                "type": "object",
                                "additionalProperties": false,
                                "description": "Approximate bounding region of the creature in the image, normalized 0–1, origin at the TOP-LEFT corner.",
                                "properties": [
                                    "x": ["type": "number", "description": "Left edge, 0 (left) to 1 (right)."],
                                    "y": ["type": "number", "description": "Top edge, 0 (top) to 1 (bottom)."],
                                    "w": ["type": "number", "description": "Width as a fraction of image width, 0–1."],
                                    "h": ["type": "number", "description": "Height as a fraction of image height, 0–1."],
                                ],
                                "required": ["x", "y", "w", "h"],
                            ],
                        ],
                        "required": ["name", "personality", "box"],
                    ],
                ],
            ],
            "required": ["creatures"],
        ]

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 2048,
            "system": systemPrompt(lang),
            "tools": [[
                "name": "report_creatures",
                "description": "Report the faces and creatures hiding in the texture, with approximate locations.",
                "input_schema": schema,
            ]],
            // Force the answer THROUGH the tool — guarantees validated structured output.
            "tool_choice": ["type": "tool", "name": "report_creatures"],
            "messages": [[
                "role": "user",
                "content": [
                    [
                        "type": "image",
                        "source": [
                            "type": "base64",
                            "media_type": "image/jpeg",
                            "data": base64,
                        ],
                    ],
                    [
                        "type": "text",
                        "text": "Regarde cette texture comme on regarde des nuages. Quelles créatures, quels visages s'y cachent ? Nomme-les.",
                    ],
                ],
            ]],
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue(anthropicVersion, forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 90

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw VisionError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw VisionError.transport("réponse non-HTTP")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw VisionError.http(status: http.statusCode, message: Self.errorMessage(from: data))
        }

        // Find the forced tool_use block and decode its `input.creatures`.
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = root["content"] as? [[String: Any]] else {
            throw VisionError.noToolUse
        }
        guard let toolUse = content.first(where: { ($0["type"] as? String) == "tool_use" }),
              let input = toolUse["input"] as? [String: Any] else {
            throw VisionError.noToolUse
        }
        guard let creatures = input["creatures"] else {
            // A well-formed tool call with no `creatures` key — treat as "nothing found".
            return []
        }
        do {
            let creaturesData = try JSONSerialization.data(withJSONObject: creatures)
            let decoded = try JSONDecoder().decode([Spotting].self, from: creaturesData)
            // Normalize the boxes defensively so the overlay always has something to draw.
            return decoded.map {
                var s = $0
                s.box = s.box.clamped
                return s
            }
        } catch {
            throw VisionError.decoding(error.localizedDescription)
        }
    }

    // MARK: System prompt

    private func systemPrompt(_ lang: AppLang) -> String {
        let language = lang == .fr
            ? "Réponds en français québécois, chaleureux et imagé."
            : "Respond in English, warm and vivid."
        return """
        You are the eye behind Pareidolia, a collectible bestiary of things-that-look-like-things. \
        Pareidolia is the human gift for seeing faces and creatures in clouds, wood grain, water \
        stains, marble, gravel, tiles. \(language)

        You are shown a single photo of some ordinary texture. Find the faces and creatures \
        genuinely suggested by its shapes, shadows, and patterns — the way a child finds a dragon \
        in a cloud. For each, give it a whimsical proper NAME (like a museum label), a one-line \
        PERSONALITY, and an APPROXIMATE bounding box in normalized 0–1 image coordinates \
        (origin top-left).

        Rules:
        - Be playful but grounded. Only name shapes the texture actually evokes — never invent \
        creatures that aren't visually there.
        - Usually find 1 to 3. Occasionally a rich texture hides more; a blank one hides none.
        - If the texture genuinely suggests nothing, return an empty creatures array. That is a \
        valid, honest answer.
        - Boxes are approximate by nature — frame the region where the creature seems to live.
        - Return ONLY the structured tool call. No prose.
        """
    }

    private static func errorMessage(from data: Data) -> String {
        if let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = root["error"] as? [String: Any],
           let message = error["message"] as? String {
            return message
        }
        return String(data: data, encoding: .utf8) ?? "erreur inconnue"
    }
}
