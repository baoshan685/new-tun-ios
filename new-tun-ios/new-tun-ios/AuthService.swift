//
//  AuthService.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import Foundation
import Combine
import Security

// MARK: - 认证相关模型
struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct RegisterRequest: Codable {
    let email: String
    let password: String
    let nickname: String
    let phone: String?
}

struct AuthResponse: Codable {
    let success: Bool
    let message: String
    let data: AuthData?
}

struct AuthData: Codable {
    let token: String
    let refreshToken: String
    let user: UserInfo
}

struct UserInfo: Codable {
    let id: String
    let email: String
    let nickname: String
    let phone: String?
    let avatar: String?
    let isPremium: Bool
    let status: String
    let createdAt: String
    let updatedAt: String
}

// MARK: - 认证错误类型
enum AuthError: Error, LocalizedError {
    case invalidCredentials
    case networkError
    case serverError(String)
    case tokenExpired
    case userNotFound
    case emailAlreadyExists
    case invalidEmail
    case weakPassword
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "邮箱或密码错误"
        case .networkError:
            return "网络连接失败，请检查网络设置"
        case .serverError(let message):
            return "服务器错误：\(message)"
        case .tokenExpired:
            return "登录已过期，请重新登录"
        case .userNotFound:
            return "用户不存在"
        case .emailAlreadyExists:
            return "邮箱已被注册"
        case .invalidEmail:
            return "邮箱格式不正确"
        case .weakPassword:
            return "密码强度不够，至少需要8位字符"
        case .unknown:
            return "未知错误"
        }
    }
}

// MARK: - 认证服务
class AuthService: ObservableObject {
    static let shared = AuthService()
    
    @Published var isAuthenticated = false
    @Published var currentUser: UserInfo?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let baseURL = "https://api.example.com" // 替换为实际API地址
    private let keychain = KeychainService.shared
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        checkAuthenticationStatus()
    }
    
    // MARK: - 公共方法
    
    func login(email: String, password: String) -> AnyPublisher<Void, AuthError> {
        guard isValidEmail(email) else {
            return Fail(error: AuthError.invalidEmail)
                .eraseToAnyPublisher()
        }
        
        guard password.count >= 6 else {
            return Fail(error: AuthError.weakPassword)
                .eraseToAnyPublisher()
        }
        
        isLoading = true
        errorMessage = nil
        
        let request = LoginRequest(email: email, password: password)
        
        return performRequest(endpoint: "/auth/login", method: "POST", body: request)
            .handleEvents(
                receiveOutput: { [weak self] response in
                    self?.handleAuthSuccess(response)
                },
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            )
            .map { _ in () }
            .eraseToAnyPublisher()
    }
    
    func register(email: String, password: String, nickname: String, phone: String? = nil) -> AnyPublisher<Void, AuthError> {
        guard isValidEmail(email) else {
            return Fail(error: AuthError.invalidEmail)
                .eraseToAnyPublisher()
        }
        
        guard password.count >= 8 else {
            return Fail(error: AuthError.weakPassword)
                .eraseToAnyPublisher()
        }
        
        isLoading = true
        errorMessage = nil
        
        let request = RegisterRequest(email: email, password: password, nickname: nickname, phone: phone)
        
        return performRequest(endpoint: "/auth/register", method: "POST", body: request)
            .handleEvents(
                receiveOutput: { [weak self] response in
                    self?.handleAuthSuccess(response)
                },
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            )
            .map { _ in () }
            .eraseToAnyPublisher()
    }
    
    func logout() {
        isLoading = true
        
        // 清除本地存储的认证信息
        keychain.deleteToken()
        keychain.deleteRefreshToken()
        
        // 更新状态
        DispatchQueue.main.async {
            self.isAuthenticated = false
            self.currentUser = nil
            self.isLoading = false
            self.errorMessage = nil
        }
        
        // 可选：通知服务器登出
        if let token = keychain.getToken() {
            performLogoutRequest(token: token)
                .sink(
                    receiveCompletion: { _ in },
                    receiveValue: { _ in }
                )
                .store(in: &cancellables)
        }
    }
    
    func refreshToken() -> AnyPublisher<Void, AuthError> {
        guard let refreshToken = keychain.getRefreshToken() else {
            return Fail(error: AuthError.tokenExpired)
                .eraseToAnyPublisher()
        }
        
        let body = ["refreshToken": refreshToken]
        
        return performRequest(endpoint: "/auth/refresh", method: "POST", body: body)
            .handleEvents(
                receiveOutput: { [weak self] response in
                    self?.handleAuthSuccess(response)
                }
            )
            .map { _ in () }
            .eraseToAnyPublisher()
    }
    
    func getCurrentUser() -> AnyPublisher<UserInfo, AuthError> {
        guard let token = keychain.getToken() else {
            return Fail(error: AuthError.tokenExpired)
                .eraseToAnyPublisher()
        }
        
        return performAuthenticatedRequest(endpoint: "/user/profile", method: "GET", token: token)
            .map { response in
                response.data?.user ?? self.currentUser!
            }
            .handleEvents(
                receiveOutput: { [weak self] user in
                    self?.currentUser = user
                }
            )
            .eraseToAnyPublisher()
    }
    
    // MARK: - 私有方法
    
    func checkAuthenticationStatus() {
        if let token = keychain.getToken(), !token.isEmpty {
            // 验证token有效性
            getCurrentUser()
                .sink(
                    receiveCompletion: { [weak self] completion in
                        if case .failure = completion {
                            self?.logout()
                        }
                    },
                    receiveValue: { [weak self] user in
                        self?.isAuthenticated = true
                        self?.currentUser = user
                    }
                )
                .store(in: &cancellables)
        }
    }
    
    private func handleAuthSuccess(_ response: AuthResponse) {
        guard let data = response.data else { return }
        
        // 保存token
        keychain.saveToken(data.token)
        keychain.saveRefreshToken(data.refreshToken)
        
        // 更新状态
        DispatchQueue.main.async {
            self.isAuthenticated = true
            self.currentUser = data.user
            self.errorMessage = nil
        }
    }
    
    private func performRequest<T: Codable>(endpoint: String, method: String, body: T) -> AnyPublisher<AuthResponse, AuthError> {
        guard let url = URL(string: baseURL + endpoint) else {
            return Fail(error: AuthError.networkError)
                .eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONEncoder().encode(body)
        } catch {
            return Fail(error: AuthError.networkError)
                .eraseToAnyPublisher()
        }
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .map(\..data)
            .decode(type: AuthResponse.self, decoder: JSONDecoder())
            .mapError { error in
                if error is DecodingError {
                    return AuthError.serverError("数据解析失败")
                } else {
                    return AuthError.networkError
                }
            }
            .flatMap { response -> AnyPublisher<AuthResponse, AuthError> in
                if response.success {
                    return Just(response)
                        .setFailureType(to: AuthError.self)
                        .eraseToAnyPublisher()
                } else {
                    return Fail(error: AuthError.serverError(response.message))
                        .eraseToAnyPublisher()
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    private func performAuthenticatedRequest(endpoint: String, method: String, token: String) -> AnyPublisher<AuthResponse, AuthError> {
        guard let url = URL(string: baseURL + endpoint) else {
            return Fail(error: AuthError.networkError)
                .eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .map(\..data)
            .decode(type: AuthResponse.self, decoder: JSONDecoder())
            .mapError { _ in AuthError.networkError }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    private func performLogoutRequest(token: String) -> AnyPublisher<Void, AuthError> {
        guard let url = URL(string: baseURL + "/auth/logout") else {
            return Fail(error: AuthError.networkError)
                .eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .map { _ in () }
            .mapError { _ in AuthError.networkError }
            .eraseToAnyPublisher()
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
}

// MARK: - Keychain服务
class KeychainService {
    static let shared = KeychainService()
    
    private let tokenKey = "auth_token"
    private let refreshTokenKey = "refresh_token"
    private let service = "com.example.new-tun-ios"
    
    private init() {}
    
    func saveToken(_ token: String) {
        save(key: tokenKey, value: token)
    }
    
    func getToken() -> String? {
        return get(key: tokenKey)
    }
    
    func deleteToken() {
        delete(key: tokenKey)
    }
    
    func saveRefreshToken(_ token: String) {
        save(key: refreshTokenKey, value: token)
    }
    
    func getRefreshToken() -> String? {
        return get(key: refreshTokenKey)
    }
    
    func deleteRefreshToken() {
        delete(key: refreshTokenKey)
    }
    
    private func save(key: String, value: String) {
        let data = value.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }
    
    private func get(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        if status == errSecSuccess,
           let data = result as? Data,
           let string = String(data: data, encoding: .utf8) {
            return string
        }
        
        return nil
    }
    
    private func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
}