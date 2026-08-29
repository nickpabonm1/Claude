import Foundation
import UIKit

struct FoodAnalysisResult: Decodable {
    let foodName: String
    let estimatedPortion: String
    let calories: Double
    let proteinGrams: Double
    let carbGrams: Double
    let fatGrams: Double
    let confidence: String
    let notes: String
}

enum FoodVisionError: LocalizedError {
    case missingAPIKey
    case invalidImage
    case requestFailed(String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Agrega tu clave de API de Anthropic en Ajustes para usar el análisis por foto."
        case .invalidImage:
            return "No se pudo procesar la imagen."
        case .requestFailed(let message):
            return "Error al analizar la foto: \(message)"
        case .invalidResponse:
            return "No se pudo interpretar la respuesta del análisis. Intenta con otra foto o completa los datos manualmente."
        }
    }
}

/// Envía una foto de comida a la API de Anthropic (Claude, modelo con visión) y obtiene una
/// estimación de calorías y macronutrientes. Requiere que el usuario configure su propia
/// clave de API en Ajustes; la clave se guarda en el Llavero (ver `KeychainService`).
final class FoodVisionService {
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let apiVersion = "2023-06-01"

    /// Modelo por defecto. El usuario puede sobreescribirlo desde Ajustes si Anthropic publica
    /// un identificador de modelo distinto con soporte de visión.
    static let defaultModel = "claude-sonnet-5"

    private var model: String {
        let stored = UserDefaults.standard.string(forKey: "anthropicModelID")
        return (stored?.isEmpty == false) ? stored! : Self.defaultModel
    }

    func analyze(image: UIImage) async throws -> FoodAnalysisResult {
        guard let apiKey = KeychainService.loadAPIKey(), !apiKey.isEmpty else {
            throw FoodVisionError.missingAPIKey
        }
        guard let jpegData = resizedJPEGData(from: image) else {
            throw FoodVisionError.invalidImage
        }
        let base64Image = jpegData.base64EncodedString()

        let prompt = """
        Eres un nutricionista experto. Analiza la comida en esta foto y estima sus calorías y \
        macronutrientes totales, considerando el tamaño de la porción visible. Si hay varios \
        alimentos, súmalos en un solo total. Responde ÚNICAMENTE con un objeto JSON válido, sin \
        texto adicional antes ni después, con este formato exacto:
        {
          "foodName": "nombre breve del platillo",
          "estimatedPortion": "descripción breve de la porción estimada",
          "calories": numero,
          "proteinGrams": numero,
          "carbGrams": numero,
          "fatGrams": numero,
          "confidence": "alta" | "media" | "baja",
          "notes": "suposiciones relevantes que hiciste al estimar"
        }
        """

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "image",
                            "source": [
                                "type": "base64",
                                "media_type": "image/jpeg",
                                "data": base64Image
                            ]
                        ],
                        [
                            "type": "text",
                            "text": prompt
                        ]
                    ]
                ]
            ]
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw FoodVisionError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = (try? JSONDecoder().decode(AnthropicErrorResponse.self, from: data))?.error.message
                ?? String(data: data, encoding: .utf8)
                ?? "HTTP \(httpResponse.statusCode)"
            throw FoodVisionError.requestFailed(message)
        }

        let decoded = try JSONDecoder().decode(AnthropicMessageResponse.self, from: data)
        guard let text = decoded.content.first(where: { $0.type == "text" })?.text else {
            throw FoodVisionError.invalidResponse
        }

        return try parseAnalysis(from: text)
    }

    private func resizedJPEGData(from image: UIImage, maxDimension: CGFloat = 1024) -> Data? {
        let size = image.size
        let scale = min(1.0, maxDimension / max(size.width, size.height))
        guard scale < 1.0 else { return image.jpegData(compressionQuality: 0.7) }

        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
        return resized.jpegData(compressionQuality: 0.7)
    }

    private func parseAnalysis(from text: String) throws -> FoodAnalysisResult {
        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}") else {
            throw FoodVisionError.invalidResponse
        }
        guard let jsonData = String(text[start...end]).data(using: .utf8) else {
            throw FoodVisionError.invalidResponse
        }
        do {
            return try JSONDecoder().decode(FoodAnalysisResult.self, from: jsonData)
        } catch {
            throw FoodVisionError.invalidResponse
        }
    }
}

private struct AnthropicMessageResponse: Decodable {
    let content: [ContentBlock]

    struct ContentBlock: Decodable {
        let type: String
        let text: String?
    }
}

private struct AnthropicErrorResponse: Decodable {
    let error: ErrorDetail
    struct ErrorDetail: Decodable {
        let message: String
    }
}
