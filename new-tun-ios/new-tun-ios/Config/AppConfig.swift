//
//  AppConfig.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/12/19.
//

import Foundation
import UIKit

struct AppConfig {
    // MARK: - App Information
    static let appName = "家庭物品整理"
    static let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    static let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    
    // MARK: - API Configuration
    struct API {
        static let baseURL = "https://api.example.com/v1"
        static let timeout: TimeInterval = 30.0
        static let maxRetryCount = 3
        static let retryDelay: TimeInterval = 1.0
    }
    
    // MARK: - AI Services Configuration
    struct AI {
        // 豆包AI配置
        struct Doubao {
            static let apiKey = Bundle.main.infoDictionary?["DOUBAO_API_KEY"] as? String ?? ""
            static let baseURL = "https://ark.cn-beijing.volces.com/api/v3"
            static let model = "ep-20241219105621-8wnzx"
            static let endpoint = "/chat/completions"
        }
        
        // 智谱GLM配置
        struct Zhipu {
            static let apiKey = Bundle.main.infoDictionary?["ZHIPU_API_KEY"] as? String ?? ""
            static let baseURL = "https://open.bigmodel.cn/api/paas/v4"
            static let model = "glm-4v-plus"
            static let endpoint = "/chat/completions"
        }
        
        // 通用配置
        static let timeout: TimeInterval = 60.0
        static let maxRetries = 3
        static let temperature: Float = 0.7
        static let maxTokens = 2048
    }
    
    // MARK: - Sync Configuration
    struct Sync {
        static let autoSyncInterval: TimeInterval = 300 // 5分钟
        static let maxSyncRetries = 3
        static let syncBatchSize = 50
        static let conflictResolutionStrategy: ConflictResolutionStrategy = .serverWins
    }
    
    // MARK: - Cache Configuration
    struct Cache {
        static let maxImageCacheSize: Int = 100 * 1024 * 1024 // 100MB
        static let imageCacheExpiry: TimeInterval = 7 * 24 * 60 * 60 // 7天
        static let maxDiskCacheSize: Int = 500 * 1024 * 1024 // 500MB
    }
    
    // MARK: - UI Configuration
    struct UI {
        static let animationDuration: TimeInterval = 0.3
        static let cornerRadius: CGFloat = 12.0
        static let shadowRadius: CGFloat = 4.0
        static let shadowOpacity: Float = 0.1
        
        // 颜色主题
        struct Colors {
            static let primary = "AccentColor"
            static let secondary = "SecondaryColor"
            static let background = "BackgroundColor"
            static let surface = "SurfaceColor"
            static let error = "ErrorColor"
            static let warning = "WarningColor"
            static let success = "SuccessColor"
        }
        
        // 字体大小
        struct FontSizes {
            static let title: CGFloat = 24.0
            static let headline: CGFloat = 20.0
            static let body: CGFloat = 16.0
            static let caption: CGFloat = 12.0
        }
    }
    
    // MARK: - Feature Flags
    struct Features {
        static let enableAIRecognition = true
        static let enableCloudSync = true
        static let enableOfflineMode = true
        static let enableBiometricAuth = true
        static let enablePushNotifications = true
        static let enableAnalytics = false
        static let enableDebugMode = false
    }
    
    // MARK: - Limits
    struct Limits {
        static let maxItemsPerCategory = 1000
        static let maxCategoriesPerUser = 50
        static let maxImageSizeBytes = 10 * 1024 * 1024 // 10MB
        static let maxImagesPerItem = 5
        static let maxTagsPerItem = 10
        static let maxDescriptionLength = 500
    }
    
    // MARK: - Storage Keys
    struct StorageKeys {
        static let userToken = "user_token"
        static let refreshToken = "refresh_token"
        static let lastSyncDate = "last_sync_date"
        static let userPreferences = "user_preferences"
        static let appSettings = "app_settings"
        static let biometricEnabled = "biometric_enabled"
        static let autoSyncEnabled = "auto_sync_enabled"
        static let notificationsEnabled = "notifications_enabled"
    }
    
    // MARK: - Notification Names
    struct Notifications {
        static let userDidLogin = Notification.Name("userDidLogin")
        static let userDidLogout = Notification.Name("userDidLogout")
        static let syncDidStart = Notification.Name("syncDidStart")
        static let syncDidComplete = Notification.Name("syncDidComplete")
        static let syncDidFail = Notification.Name("syncDidFail")
        static let networkStatusChanged = Notification.Name("networkStatusChanged")
        static let itemDidUpdate = Notification.Name("itemDidUpdate")
        static let categoryDidUpdate = Notification.Name("categoryDidUpdate")
    }
}

// MARK: - Conflict Resolution Strategy
enum ConflictResolutionStrategy {
    case clientWins
    case serverWins
    case manual
    case mostRecent
}

// MARK: - Environment
enum Environment {
    case development
    case staging
    case production
    
    static var current: Environment {
        #if DEBUG
        return .development
        #elseif STAGING
        return .staging
        #else
        return .production
        #endif
    }
    
    var apiBaseURL: String {
        switch self {
        case .development:
            return "https://dev-api.example.com/v1"
        case .staging:
            return "https://staging-api.example.com/v1"
        case .production:
            return "https://api.example.com/v1"
        }
    }
    
    var enableLogging: Bool {
        switch self {
        case .development, .staging:
            return true
        case .production:
            return false
        }
    }
}

// MARK: - App Configuration Extension
extension AppConfig {
    static func configure() {
        // 配置网络
        NetworkConfig.configure()
        
        // 配置UI外观
        configureAppearance()
        
        // 配置通知
        configureNotifications()
    }
    
    private static func configureAppearance() {
        // 配置导航栏外观
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        
        // 配置TabBar外观
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        UITabBar.appearance().standardAppearance = tabBarAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance
    }
    
    private static func configureNotifications() {
        // 配置本地通知
        if Features.enablePushNotifications {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
                if granted {
                    DispatchQueue.main.async {
                        UIApplication.shared.registerForRemoteNotifications()
                    }
                }
            }
        }
    }
}