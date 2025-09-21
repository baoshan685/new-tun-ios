//
//  App.swift
//  new-tun-ios
//
//  Created by Assistant on 2024/01/01.
//

import SwiftUI
import CoreData
import UserNotifications

@main
struct NewTunApp: App {
    // MARK: - Properties
    let persistenceController = PersistenceController.shared
    
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var itemViewModel = ItemViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()
    @StateObject private var notificationService = NotificationService.shared
    
    @Environment(\.scenePhase) private var scenePhase
    
    // MARK: - App Body
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(authViewModel)
                .environmentObject(itemViewModel)
                .environmentObject(categoryViewModel)
                .environmentObject(notificationService)
                .onAppear {
                    setupApp()
                }
                .onChange(of: scenePhase) { phase in
                    handleScenePhaseChange(phase)
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)) { _ in
                    saveContext()
                }
        }
    }
    
    // MARK: - App Setup
    private func setupApp() {
        // 配置通知服务
        setupNotifications()
        
        // 配置网络监控
        NetworkMonitor.shared.startMonitoring()
        
        // 设置用户认证状态监听
        setupAuthStateListener()
        
        // 配置应用外观
        configureAppearance()
        
        print("应用启动完成")
    }
    
    private func setupNotifications() {
        Task {
            do {
                let granted = try await notificationService.requestPermission()
                if granted {
                    print("通知权限已授予")
                    // 设置默认通知
                    setupDefaultNotifications()
                } else {
                    print("通知权限被拒绝")
                }
            } catch {
                print("请求通知权限失败: \(error.localizedDescription)")
            }
        }
    }
    
    private func setupDefaultNotifications() {
        // 设置每日提醒检查过期物品
        let dailyReminder = NotificationContent(
            title: "物品检查提醒",
            body: "记得检查今天是否有物品即将过期",
            sound: .default,
            badge: nil,
            userInfo: ["type": "daily_reminder"]
        )
        
        let dailyTrigger = NotificationTrigger.timeInterval(
            interval: 24 * 60 * 60, // 24小时
            repeats: true
        )
        
        notificationService.scheduleNotification(
            id: "daily_reminder",
            content: dailyReminder,
            trigger: dailyTrigger
        ) { result in
            switch result {
            case .success:
                print("每日提醒设置成功")
            case .failure(let error):
                print("每日提醒设置失败: \(error.localizedDescription)")
            }
        }
    }
    
    private func setupAuthStateListener() {
        // 监听用户登录状态变化
        authViewModel.$isAuthenticated
            .sink { isAuthenticated in
                if isAuthenticated {
                    // 用户已登录，设置视图模型的当前用户
                    if let user = authViewModel.currentUser {
                        itemViewModel.setCurrentUser(user)
                        categoryViewModel.setCurrentUser(user)
                        
                        // 创建默认分类（如果是新用户）
                        if categoryViewModel.categories.isEmpty {
                            categoryViewModel.createDefaultCategories()
                        }
                    }
                } else {
                    // 用户已登出，清理数据
                    itemViewModel.setCurrentUser(User())
                    categoryViewModel.setCurrentUser(User())
                }
            }
            .store(in: &authViewModel.cancellables)
    }
    
    private func configureAppearance() {
        // 配置导航栏外观
        let navBarAppearance = UINavigationBarAppearance()
        navBarAppearance.configureWithOpaqueBackground()
        navBarAppearance.backgroundColor = UIColor.systemBackground
        navBarAppearance.titleTextAttributes = [.foregroundColor: UIColor.label]
        navBarAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.label]
        
        UINavigationBar.appearance().standardAppearance = navBarAppearance
        UINavigationBar.appearance().compactAppearance = navBarAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navBarAppearance
        
        // 配置标签栏外观
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        tabBarAppearance.backgroundColor = UIColor.systemBackground
        
        UITabBar.appearance().standardAppearance = tabBarAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance
        
        // 配置颜色主题
        UIView.appearance(whenContainedInInstancesOf: [UIAlertController.self]).tintColor = UIColor.systemBlue
    }
    
    // MARK: - Scene Phase Handling
    private func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .active:
            print("应用变为活跃状态")
            // 检查过期物品并发送通知
            checkExpiringItems()
            
        case .inactive:
            print("应用变为非活跃状态")
            saveContext()
            
        case .background:
            print("应用进入后台")
            saveContext()
            scheduleBackgroundTasks()
            
        @unknown default:
            break
        }
    }
    
    private func checkExpiringItems() {
        guard authViewModel.isAuthenticated,
              let user = authViewModel.currentUser else {
            return
        }
        
        // 获取即将过期的物品
        let request: NSFetchRequest<Item> = Item.fetchRequest()
        let threeDaysFromNow = Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
        
        request.predicate = NSPredicate(
            format: "user == %@ AND expirationDate != nil AND expirationDate <= %@ AND expirationDate >= %@",
            user, threeDaysFromNow as NSDate, Date() as NSDate
        )
        
        do {
            let expiringItems = try persistenceController.container.viewContext.fetch(request)
            
            if !expiringItems.isEmpty {
                sendExpirationNotification(for: expiringItems)
            }
        } catch {
            print("检查过期物品失败: \(error.localizedDescription)")
        }
    }
    
    private func sendExpirationNotification(for items: [Item]) {
        let itemNames = items.prefix(3).compactMap { $0.name }.joined(separator: "、")
        let remainingCount = max(0, items.count - 3)
        
        var body = "\(itemNames)"
        if remainingCount > 0 {
            body += "等\(items.count)件物品即将过期"
        } else {
            body += "即将过期"
        }
        
        let content = NotificationContent(
            title: "物品即将过期",
            body: body,
            sound: .default,
            badge: items.count,
            userInfo: ["type": "expiration_warning", "item_count": items.count]
        )
        
        notificationService.scheduleNotification(
            id: "expiration_warning_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: .immediate
        ) { result in
            switch result {
            case .success:
                print("过期提醒发送成功")
            case .failure(let error):
                print("过期提醒发送失败: \(error.localizedDescription)")
            }
        }
    }
    
    private func scheduleBackgroundTasks() {
        // 在这里可以注册后台任务
        // 例如：数据同步、过期检查等
    }
    
    // MARK: - Data Persistence
    private func saveContext() {
        persistenceController.save()
    }
}

// MARK: - Network Monitor
class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()
    
    @Published var isConnected = true
    @Published var connectionType: ConnectionType = .wifi
    
    enum ConnectionType {
        case wifi
        case cellular
        case none
    }
    
    private init() {}
    
    func startMonitoring() {
        // 实现网络监控逻辑
        // 这里可以使用 Network framework
        print("开始网络监控")
    }
    
    func stopMonitoring() {
        print("停止网络监控")
    }
}

// MARK: - App Delegate
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        print("应用启动")
        return true
    }
    
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let tokenParts = deviceToken.map { data in String(format: "%02.2hhx", data) }
        let token = tokenParts.joined()
        print("设备令牌: \(token)")
        
        // 将设备令牌发送到服务器
        // NetworkService.shared.registerDeviceToken(token)
    }
    
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("注册远程通知失败: \(error.localizedDescription)")
    }
}

// MARK: - Preview Support
#if DEBUG
struct NewTunApp_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
            .environmentObject(AuthViewModel.preview)
            .environmentObject(ItemViewModel.preview)
            .environmentObject(CategoryViewModel.preview)
    }
}
#endif