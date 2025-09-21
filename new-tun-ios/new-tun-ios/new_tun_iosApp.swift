//
//  new_tun_iosApp.swift
//  new-tun-ios
//
//  Created by Assistant on 2024/01/01.
//

import SwiftUI
import CoreData

@main
struct new_tun_iosApp: App {
    // MARK: - Properties
    
    let persistenceController = PersistenceController.shared
    
    @StateObject private var authService = AuthenticationService.shared
    @StateObject private var networkService = NetworkService.shared
    @StateObject private var syncService = SyncService.shared
    @StateObject private var notificationService = NotificationService.shared
    
    // MARK: - App Lifecycle
    
    init() {
        configureAppearance()
        setupServices()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.viewContext)
                .environmentObject(authService)
                .environmentObject(networkService)
                .environmentObject(syncService)
                .environmentObject(notificationService)
                .onAppear {
                    setupAppOnLaunch()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                    handleAppDidEnterBackground()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                    handleAppWillEnterForeground()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)) { _ in
                    handleAppWillTerminate()
                }
        }
    }
    
    // MARK: - Configuration
    
    private func configureAppearance() {
        // 配置导航栏外观
        let navBarAppearance = UINavigationBarAppearance()
        navBarAppearance.configureWithOpaqueBackground()
        navBarAppearance.backgroundColor = UIColor.systemBackground
        navBarAppearance.shadowColor = UIColor.clear
        
        UINavigationBar.appearance().standardAppearance = navBarAppearance
        UINavigationBar.appearance().compactAppearance = navBarAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navBarAppearance
        
        // 配置标签栏外观
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        tabBarAppearance.backgroundColor = UIColor.systemBackground
        
        UITabBar.appearance().standardAppearance = tabBarAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance
        
        // 配置色调
        UIView.appearance().tintColor = UIColor.systemBlue
    }
    
    private func setupServices() {
        // 配置网络服务
        NetworkService.shared.configure()
        
        // 配置同步服务
        SyncService.shared.configure()
        
        // 配置通知服务
        Task {
            await NotificationService.shared.requestPermission()
        }
    }
    
    // MARK: - App Lifecycle Handlers
    
    private func setupAppOnLaunch() {
        // 检查认证状态
        authService.checkAuthenticationStatus()
        
        // 启动同步服务
        if authService.isAuthenticated {
            syncService.startAutoSync()
        }
        
        // 注册通知类别
        notificationService.registerNotificationCategories()
        
        // 检查应用更新
        checkForAppUpdates()
        
        // 清理过期数据
        cleanupExpiredData()
    }
    
    private func handleAppDidEnterBackground() {
        // 保存数据
        persistenceController.save()
        
        // 暂停同步
        syncService.pauseAutoSync()
        
        // 调度后台任务
        scheduleBackgroundTasks()
    }
    
    private func handleAppWillEnterForeground() {
        // 恢复同步
        if authService.isAuthenticated {
            syncService.resumeAutoSync()
        }
        
        // 刷新认证状态
        authService.refreshTokenIfNeeded()
        
        // 检查网络状态
        networkService.checkNetworkStatus()
    }
    
    private func handleAppWillTerminate() {
        // 保存数据
        persistenceController.save()
        
        // 停止服务
        syncService.stopAutoSync()
        networkService.stopNetworkMonitoring()
    }
    
    // MARK: - Helper Methods
    
    private func checkForAppUpdates() {
        // 检查应用更新逻辑
        // 可以调用App Store API或自定义更新检查
    }
    
    private func cleanupExpiredData() {
        Task {
            do {
                // 清理过期的同步记录（超过30天）
                let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
                let predicate = NSPredicate(format: "createdAt < %@", thirtyDaysAgo as NSDate)
                
                try persistenceController.batchDelete(
                    entity: SyncRecord.self,
                    predicate: predicate
                )
                
                // 清理已删除的物品（软删除超过7天）
                let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
                let deletedItemsPredicate = NSPredicate(
                    format: "isMarkedDeleted == YES AND updatedAt < %@",
                    sevenDaysAgo as NSDate
                )
                
                try persistenceController.batchDelete(
                    entity: Item.self,
                    predicate: deletedItemsPredicate
                )
                
                print("Cleanup completed successfully")
            } catch {
                print("Failed to cleanup expired data: \(error)")
            }
        }
    }
    
    private func scheduleBackgroundTasks() {
        // 调度后台同步任务
        notificationService.scheduleBackgroundSync()
        
        // 调度过期提醒
        scheduleExpiryReminders()
    }
    
    private func scheduleExpiryReminders() {
        Task {
            do {
                // 获取即将过期的物品
                let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
                
                let predicate = NSPredicate(
                    format: "expiryDate != nil AND expiryDate >= %@ AND expiryDate <= %@ AND isMarkedDeleted == NO",
                    tomorrow as NSDate,
                    nextWeek as NSDate
                )
                
                let expiringItems: [Item] = try persistenceController.fetch(
                    entity: Item.self,
                    predicate: predicate
                )
                
                // 为每个即将过期的物品调度通知
                for item in expiringItems {
                    guard let expiryDate = item.expiryDate,
                          let itemName = item.name else { continue }
                    
                    let reminderDate = Calendar.current.date(
                        byAdding: .hour,
                        value: -24,
                        to: expiryDate
                    ) ?? expiryDate
                    
                    let config = NotificationConfig(
                        title: "物品即将过期",
                        body: "\(itemName) 将在明天过期，请及时处理。",
                        scheduledDate: reminderDate,
                        type: .expiry,
                        userInfo: ["itemId": item.id?.uuidString ?? ""]
                    )
                    
                    try await notificationService.scheduleNotification(config)
                }
            } catch {
                print("Failed to schedule expiry reminders: \(error)")
            }
        }
    }
}

// MARK: - App Configuration

struct AppConfig {
    static let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    static let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    static let appName = Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String ?? "家庭物品整理"
    
    // API配置
    static let baseURL = "https://api.example.com"
    static let apiVersion = "v1"
    
    // 功能开关
    static let enableAIRecognition = true
    static let enableCloudSync = true
    static let enablePushNotifications = true
    
    // 缓存配置
    static let maxCacheSize: Int64 = 100 * 1024 * 1024 // 100MB
    static let cacheExpirationDays = 7
    
    // 同步配置
    static let syncIntervalMinutes = 15
    static let maxSyncRetries = 3
    
    // AI服务配置
    static let aiRecognitionTimeout: TimeInterval = 30
    static let maxImageSize: Int = 5 * 1024 * 1024 // 5MB
}

// MARK: - Environment Keys

struct PersistenceControllerKey: EnvironmentKey {
    static let defaultValue = PersistenceController.shared
}

extension EnvironmentValues {
    var persistenceController: PersistenceController {
        get { self[PersistenceControllerKey.self] }
        set { self[PersistenceControllerKey.self] = newValue }
    }
}

// MARK: - App State Management

class AppStateManager: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    static let shared = AppStateManager()
    
    private init() {}
    
    func showError(_ message: String) {
        DispatchQueue.main.async {
            self.errorMessage = message
            self.showError = true
        }
    }
    
    func clearError() {
        DispatchQueue.main.async {
            self.errorMessage = nil
            self.showError = false
        }
    }
    
    func setLoading(_ loading: Bool) {
        DispatchQueue.main.async {
            self.isLoading = loading
        }
    }
}