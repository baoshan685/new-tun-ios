//
//  AIService.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import Foundation
import Combine
import UIKit
import CoreData

// MARK: - AI识别相关模型
struct AIRecognitionRequest: Codable {
    let image: String // Base64编码的图片
    let type: String // "item" 或 "receipt"
    let prompt: String?
}

struct AIRecognitionResponse: Codable {
    let success: Bool
    let message: String
    let data: AIRecognitionData?
}

struct AIRecognitionData: Codable {
    let items: [RecognizedItem]?
    let confidence: Double
    let processingTime: Double
    let provider: String // "doubao" 或 "zhipu"
}

struct RecognizedItem: Codable {
    let name: String
    let brand: String?
    let category: String?
    let quantity: Int?
    let unit: String?
    let price: Double?
    let expiryDate: String?
    let confidence: Double
    let barcode: String?
}

// MARK: - 豆包AI模型
struct DoubaoRequest: Codable {
    let model: String
    let messages: [DoubaoMessage]
    let temperature: Double
    let maxTokens: Int
    
    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case temperature
        case maxTokens = "max_tokens"
    }
}

struct DoubaoMessage: Codable {
    let role: String
    let content: [DoubaoContent]
}

struct DoubaoContent: Codable {
    let type: String
    let text: String?
    let imageUrl: DoubaoImageUrl?
    
    enum CodingKeys: String, CodingKey {
        case type
        case text
        case imageUrl = "image_url"
    }
}

struct DoubaoImageUrl: Codable {
    let url: String
}

struct DoubaoResponse: Codable {
    let choices: [DoubaoChoice]
    let usage: DoubaoUsage?
}

struct DoubaoChoice: Codable {
    let message: DoubaoResponseMessage
}

struct DoubaoResponseMessage: Codable {
    let content: String
}

struct DoubaoUsage: Codable {
    let totalTokens: Int
    
    enum CodingKeys: String, CodingKey {
        case totalTokens = "total_tokens"
    }
}

// MARK: - 智谱GLM模型
struct ZhipuRequest: Codable {
    let model: String
    let messages: [ZhipuMessage]
    let temperature: Double
    let maxTokens: Int
    
    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case temperature
        case maxTokens = "max_tokens"
    }
}

struct ZhipuMessage: Codable {
    let role: String
    let content: [ZhipuContent]
}

struct ZhipuContent: Codable {
    let type: String
    let text: String?
    let imageUrl: ZhipuImageUrl?
    
    enum CodingKeys: String, CodingKey {
        case type
        case text
        case imageUrl = "image_url"
    }
}

struct ZhipuImageUrl: Codable {
    let url: String
}

struct ZhipuResponse: Codable {
    let choices: [ZhipuChoice]
    let usage: ZhipuUsage?
}

struct ZhipuChoice: Codable {
    let message: ZhipuResponseMessage
}

struct ZhipuResponseMessage: Codable {
    let content: String
}

struct ZhipuUsage: Codable {
    let totalTokens: Int
    
    enum CodingKeys: String, CodingKey {
        case totalTokens = "total_tokens"
    }
}

// MARK: - AI错误类型
enum AIError: Error, LocalizedError {
    case networkError
    case serverError(String)
    case invalidImage
    case apiKeyMissing
    case rateLimitExceeded
    case parseError
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .networkError:
            return "网络连接失败"
        case .serverError(let message):
            return "AI服务错误：\(message)"
        case .invalidImage:
            return "图片格式不正确"
        case .apiKeyMissing:
            return "AI服务配置错误"
        case .rateLimitExceeded:
            return "请求频率过高，请稍后再试"
        case .parseError:
            return "AI识别结果解析失败"
        case .unknown:
            return "未知错误"
        }
    }
}

// MARK: - AI识别服务
class AIService: ObservableObject {
    static let shared = AIService()
    
    @Published var isProcessing = false
    @Published var errorMessage: String?
    @Published var lastRecognitionResult: [RecognizedItem] = []
    
    private let doubaoAPIKey = "your_doubao_api_key" // 替换为实际API Key
    private let zhipuAPIKey = "your_zhipu_api_key" // 替换为实际API Key
    private let doubaoBaseURL = "https://ark.cn-beijing.volces.com/api/v3"
    private let zhipuBaseURL = "https://open.bigmodel.cn/api/paas/v4"
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {}
    
    // MARK: - 公共方法
    
    func recognizeItem(from image: UIImage, useDoubao: Bool = true) -> AnyPublisher<[RecognizedItem], AIError> {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            return Fail(error: AIError.invalidImage)
                .eraseToAnyPublisher()
        }
        
        let base64Image = imageData.base64EncodedString()
        let prompt = generateItemRecognitionPrompt()
        
        isProcessing = true
        errorMessage = nil
        
        let publisher = useDoubao ? 
            recognizeWithDoubao(base64Image: base64Image, prompt: prompt) :
            recognizeWithZhipu(base64Image: base64Image, prompt: prompt)
        
        return publisher
            .handleEvents(
                receiveOutput: { [weak self] items in
                    self?.lastRecognitionResult = items
                    self?.saveRecognitionHistory(items: items, type: "item")
                },
                receiveCompletion: { [weak self] completion in
                    self?.isProcessing = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            )
            .eraseToAnyPublisher()
    }
    
    func recognizeReceipt(from image: UIImage, useDoubao: Bool = true) -> AnyPublisher<[RecognizedItem], AIError> {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            return Fail(error: AIError.invalidImage)
                .eraseToAnyPublisher()
        }
        
        let base64Image = imageData.base64EncodedString()
        let prompt = generateReceiptRecognitionPrompt()
        
        isProcessing = true
        errorMessage = nil
        
        let publisher = useDoubao ? 
            recognizeWithDoubao(base64Image: base64Image, prompt: prompt) :
            recognizeWithZhipu(base64Image: base64Image, prompt: prompt)
        
        return publisher
            .handleEvents(
                receiveOutput: { [weak self] items in
                    self?.lastRecognitionResult = items
                    self?.saveRecognitionHistory(items: items, type: "receipt")
                },
                receiveCompletion: { [weak self] completion in
                    self?.isProcessing = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            )
            .eraseToAnyPublisher()
    }
    
    func getRecognitionHistory() -> [AIRecognitionHistory] {
        let context = PersistenceController.shared.container.viewContext
        let request: NSFetchRequest<AIRecognitionHistory> = AIRecognitionHistory.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \AIRecognitionHistory.createdAt, ascending: false)]
        request.fetchLimit = 50
        
        do {
            return try context.fetch(request)
        } catch {
            print("获取识别历史失败: \(error)")
            return []
        }
    }
    
    // MARK: - 私有方法
    
    private func recognizeWithDoubao(base64Image: String, prompt: String) -> AnyPublisher<[RecognizedItem], AIError> {
        guard !doubaoAPIKey.isEmpty && doubaoAPIKey != "your_doubao_api_key" else {
            return Fail(error: AIError.apiKeyMissing)
                .eraseToAnyPublisher()
        }
        
        let imageUrl = "data:image/jpeg;base64,\(base64Image)"
        
        let request = DoubaoRequest(
            model: "ep-20241215140359-8xqvs", // 替换为实际模型ID
            messages: [
                DoubaoMessage(
                    role: "user",
                    content: [
                        DoubaoContent(type: "text", text: prompt, imageUrl: nil),
                        DoubaoContent(type: "image_url", text: nil, imageUrl: DoubaoImageUrl(url: imageUrl))
                    ]
                )
            ],
            temperature: 0.1,
            maxTokens: 2048
        )
        
        return performDoubaoRequest(request)
            .flatMap { response -> AnyPublisher<[RecognizedItem], AIError> in
                guard let content = response.choices.first?.message.content else {
                    return Fail(error: AIError.parseError)
                        .eraseToAnyPublisher()
                }
                
                return self.parseAIResponse(content)
            }
            .eraseToAnyPublisher()
    }
    
    private func recognizeWithZhipu(base64Image: String, prompt: String) -> AnyPublisher<[RecognizedItem], AIError> {
        guard !zhipuAPIKey.isEmpty && zhipuAPIKey != "your_zhipu_api_key" else {
            return Fail(error: AIError.apiKeyMissing)
                .eraseToAnyPublisher()
        }
        
        let imageUrl = "data:image/jpeg;base64,\(base64Image)"
        
        let request = ZhipuRequest(
            model: "glm-4v-plus",
            messages: [
                ZhipuMessage(
                    role: "user",
                    content: [
                        ZhipuContent(type: "text", text: prompt, imageUrl: nil),
                        ZhipuContent(type: "image_url", text: nil, imageUrl: ZhipuImageUrl(url: imageUrl))
                    ]
                )
            ],
            temperature: 0.1,
            maxTokens: 2048
        )
        
        return performZhipuRequest(request)
            .flatMap { response -> AnyPublisher<[RecognizedItem], AIError> in
                guard let content = response.choices.first?.message.content else {
                    return Fail(error: AIError.parseError)
                        .eraseToAnyPublisher()
                }
                
                return self.parseAIResponse(content)
            }
            .eraseToAnyPublisher()
    }
    
    private func performDoubaoRequest(_ request: DoubaoRequest) -> AnyPublisher<DoubaoResponse, AIError> {
        guard let url = URL(string: "\(doubaoBaseURL)/chat/completions") else {
            return Fail(error: AIError.networkError)
                .eraseToAnyPublisher()
        }
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(doubaoAPIKey)", forHTTPHeaderField: "Authorization")
        
        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
        } catch {
            return Fail(error: AIError.networkError)
                .eraseToAnyPublisher()
        }
        
        return URLSession.shared.dataTaskPublisher(for: urlRequest)
            .map(\..data)
            .decode(type: DoubaoResponse.self, decoder: JSONDecoder())
            .mapError { error in
                if error is DecodingError {
                    return AIError.parseError
                } else {
                    return AIError.networkError
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    private func performZhipuRequest(_ request: ZhipuRequest) -> AnyPublisher<ZhipuResponse, AIError> {
        guard let url = URL(string: "\(zhipuBaseURL)/chat/completions") else {
            return Fail(error: AIError.networkError)
                .eraseToAnyPublisher()
        }
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(zhipuAPIKey)", forHTTPHeaderField: "Authorization")
        
        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
        } catch {
            return Fail(error: AIError.networkError)
                .eraseToAnyPublisher()
        }
        
        return URLSession.shared.dataTaskPublisher(for: urlRequest)
            .map(\..data)
            .decode(type: ZhipuResponse.self, decoder: JSONDecoder())
            .mapError { error in
                if error is DecodingError {
                    return AIError.parseError
                } else {
                    return AIError.networkError
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    private func parseAIResponse(_ content: String) -> AnyPublisher<[RecognizedItem], AIError> {
        // 尝试解析JSON格式的响应
        if let jsonData = content.data(using: .utf8) {
            do {
                let items = try JSONDecoder().decode([RecognizedItem].self, from: jsonData)
                return Just(items)
                    .setFailureType(to: AIError.self)
                    .eraseToAnyPublisher()
            } catch {
                // JSON解析失败，尝试文本解析
                return parseTextResponse(content)
            }
        }
        
        return parseTextResponse(content)
    }
    
    private func parseTextResponse(_ content: String) -> AnyPublisher<[RecognizedItem], AIError> {
        // 简单的文本解析逻辑
        var items: [RecognizedItem] = []
        
        let lines = content.components(separatedBy: .newlines)
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedLine.isEmpty && !trimmedLine.hasPrefix("#") && !trimmedLine.hasPrefix("*") {
                // 尝试提取物品信息
                let components = trimmedLine.components(separatedBy: ",")
                if components.count >= 1 {
                    let name = components[0].trimmingCharacters(in: .whitespacesAndNewlines)
                    let brand = components.count > 1 ? components[1].trimmingCharacters(in: .whitespacesAndNewlines) : nil
                    let category = components.count > 2 ? components[2].trimmingCharacters(in: .whitespacesAndNewlines) : nil
                    
                    let item = RecognizedItem(
                        name: name,
                        brand: brand?.isEmpty == false ? brand : nil,
                        category: category?.isEmpty == false ? category : nil,
                        quantity: 1,
                        unit: "个",
                        price: nil,
                        expiryDate: nil,
                        confidence: 0.8,
                        barcode: nil
                    )
                    items.append(item)
                }
            }
        }
        
        return Just(items)
            .setFailureType(to: AIError.self)
            .eraseToAnyPublisher()
    }
    
    private func generateItemRecognitionPrompt() -> String {
        return """
        请识别图片中的物品，并以JSON格式返回结果。每个物品包含以下字段：
        - name: 物品名称（必填）
        - brand: 品牌（可选）
        - category: 分类（可选，如：食品、饮料、日用品等）
        - quantity: 数量（可选，默认1）
        - unit: 单位（可选，如：个、盒、瓶等）
        - price: 价格（可选）
        - expiryDate: 保质期（可选，格式：YYYY-MM-DD）
        - confidence: 识别置信度（0-1之间）
        - barcode: 条形码（可选）
        
        请返回JSON数组格式，例如：
        [
          {
            "name": "纯牛奶",
            "brand": "蒙牛",
            "category": "食品",
            "quantity": 1,
            "unit": "盒",
            "confidence": 0.95
          }
        ]
        """
    }
    
    private func generateReceiptRecognitionPrompt() -> String {
        return """
        请识别购物小票中的商品信息，并以JSON格式返回结果。每个商品包含以下字段：
        - name: 商品名称（必填）
        - brand: 品牌（可选）
        - category: 分类（可选）
        - quantity: 数量（从小票中提取）
        - unit: 单位（可选）
        - price: 单价（从小票中提取）
        - confidence: 识别置信度（0-1之间）
        
        请仔细识别小票上的商品名称、数量和价格信息，返回JSON数组格式。
        """
    }
    
    private func saveRecognitionHistory(items: [RecognizedItem], type: String) {
        let context = PersistenceController.shared.container.viewContext
        
        for item in items {
            let history = AIRecognitionHistory(context: context)
            history.id = UUID()
            history.recognitionType = type
            history.result = ["name": item.name, "brand": item.brand ?? "", "category": item.category ?? ""] as NSObject
            history.confidence = item.confidence
            history.createdAt = Date()
            
            // 关联当前用户
            let userRequest: NSFetchRequest<User> = User.fetchRequest()
            userRequest.fetchLimit = 1
            if let user = try? context.fetch(userRequest).first {
                history.user = user
            }
        }
        
        PersistenceController.shared.save()
    }
}