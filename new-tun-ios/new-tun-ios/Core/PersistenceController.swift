//
//  PersistenceController.swift
//  new-tun-ios
//
//  Created by Assistant on 2024/01/01.
//

import CoreData
import Foundation

class PersistenceController: ObservableObject {
    static let shared = PersistenceController()
    
    // MARK: - Properties
    
    let container: NSPersistentContainer
    
    // MARK: - Computed Properties
    
    var viewContext: NSManagedObjectContext {
        container.viewContext
    }
    
    var backgroundContext: NSManagedObjectContext {
        container.newBackgroundContext()
    }
    
    // MARK: - Initializers
    
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "DataModel")
        
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        
        // 配置持久化存储
        configurePersistentStore()
        
        // 加载持久化存储
        container.loadPersistentStores { [weak self] _, error in
            if let error = error as NSError? {
                print("Core Data error: \(error), \(error.userInfo)")
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
            
            self?.configureContext()
        }
    }
    
    // MARK: - Configuration
    
    private func configurePersistentStore() {
        guard let description = container.persistentStoreDescriptions.first else {
            fatalError("Failed to retrieve a persistent store description.")
        }
        
        // 启用持久化历史跟踪
        description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
        
        // 启用轻量级迁移
        description.shouldMigrateStoreAutomatically = true
        description.shouldInferMappingModelAutomatically = true
        
        // 设置文件保护
        description.setOption(FileProtectionType.complete as NSString, forKey: NSPersistentStoreFileProtectionKey)
    }
    
    private func configureContext() {
        // 配置主上下文
        viewContext.automaticallyMergesChangesFromParent = true
        viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        // 监听远程变化
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRemoteStoreChange),
            name: .NSPersistentStoreRemoteChange,
            object: container.persistentStoreCoordinator
        )
    }
    
    // MARK: - Remote Change Handling
    
    @objc private func handleRemoteStoreChange(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.viewContext.refreshAllObjects()
        }
    }
    
    // MARK: - Save Methods
    
    func save() {
        save(context: viewContext)
    }
    
    func save(context: NSManagedObjectContext) {
        guard context.hasChanges else { return }
        
        do {
            try context.save()
        } catch {
            print("Failed to save context: \(error)")
            
            // 尝试回滚
            context.rollback()
            
            // 发送错误通知
            NotificationCenter.default.post(
                name: .coreDataSaveError,
                object: nil,
                userInfo: ["error": error]
            )
        }
    }
    
    func saveBackground(_ block: @escaping (NSManagedObjectContext) -> Void) {
        let context = backgroundContext
        
        context.perform {
            block(context)
            
            if context.hasChanges {
                do {
                    try context.save()
                } catch {
                    print("Failed to save background context: \(error)")
                }
            }
        }
    }
    
    // MARK: - Batch Operations
    
    func batchDelete<T: NSManagedObject>(
        entity: T.Type,
        predicate: NSPredicate? = nil
    ) throws {
        let request = NSFetchRequest<NSFetchRequestResult>(entityName: String(describing: entity))
        request.predicate = predicate
        
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
        deleteRequest.resultType = .resultTypeObjectIDs
        
        let result = try viewContext.execute(deleteRequest) as? NSBatchDeleteResult
        let objectIDArray = result?.result as? [NSManagedObjectID] ?? []
        
        let changes = [NSDeletedObjectsKey: objectIDArray]
        NSManagedObjectContext.mergeChanges(fromRemoteContextSave: changes, into: [viewContext])
    }
    
    func batchUpdate<T: NSManagedObject>(
        entity: T.Type,
        predicate: NSPredicate? = nil,
        propertiesToUpdate: [String: Any]
    ) throws {
        let request = NSBatchUpdateRequest(entityName: String(describing: entity))
        request.predicate = predicate
        request.propertiesToUpdate = propertiesToUpdate
        request.resultType = .updatedObjectIDsResultType
        
        let result = try viewContext.execute(request) as? NSBatchUpdateResult
        let objectIDArray = result?.result as? [NSManagedObjectID] ?? []
        
        let changes = [NSUpdatedObjectsKey: objectIDArray]
        NSManagedObjectContext.mergeChanges(fromRemoteContextSave: changes, into: [viewContext])
    }
    
    // MARK: - Fetch Methods
    
    func fetch<T: NSManagedObject>(
        entity: T.Type,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [],
        limit: Int? = nil,
        context: NSManagedObjectContext? = nil
    ) throws -> [T] {
        let request = NSFetchRequest<T>(entityName: String(describing: entity))
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        
        if let limit = limit {
            request.fetchLimit = limit
        }
        
        let contextToUse = context ?? viewContext
        return try contextToUse.fetch(request)
    }
    
    func fetchFirst<T: NSManagedObject>(
        entity: T.Type,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [],
        context: NSManagedObjectContext? = nil
    ) throws -> T? {
        let results: [T] = try fetch(
            entity: entity,
            predicate: predicate,
            sortDescriptors: sortDescriptors,
            limit: 1,
            context: context
        )
        return results.first
    }
    
    func count<T: NSManagedObject>(
        entity: T.Type,
        predicate: NSPredicate? = nil,
        context: NSManagedObjectContext? = nil
    ) throws -> Int {
        let request = NSFetchRequest<T>(entityName: String(describing: entity))
        request.predicate = predicate
        
        let contextToUse = context ?? viewContext
        return try contextToUse.count(for: request)
    }
    
    // MARK: - Entity Creation
    
    func createEntity<T: NSManagedObject>(
        entity: T.Type,
        context: NSManagedObjectContext? = nil
    ) -> T {
        let contextToUse = context ?? viewContext
        return T(context: contextToUse)
    }
    
    // MARK: - Delete Methods
    
    func delete(_ object: NSManagedObject, context: NSManagedObjectContext? = nil) {
        let contextToUse = context ?? viewContext
        contextToUse.delete(object)
    }
    
    func deleteAll<T: NSManagedObject>(entity: T.Type) throws {
        try batchDelete(entity: entity)
    }
    
    // MARK: - Migration Support
    
    func performMigrationIfNeeded() {
        // 检查是否需要迁移
        // 这里可以添加自定义迁移逻辑
    }
    
    // MARK: - Cleanup
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - Preview Support

extension PersistenceController {
    static var preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        let context = controller.viewContext
        
        // 创建预览数据
        createPreviewData(in: context)
        
        return controller
    }()
    
    private static func createPreviewData(in context: NSManagedObjectContext) {
        // 创建用户
        let user = User(context: context)
        user.id = UUID()
        user.username = "preview_user"
        user.email = "preview@example.com"
        user.nickname = "预览用户"
        user.createdAt = Date()
        user.updatedAt = Date()
        user.isActive = true
        
        // 创建分类
        let categories = [
            ("食品", "fork.knife", "#FF6B6B"),
            ("衣物", "tshirt", "#4ECDC4"),
            ("电子产品", "laptopcomputer", "#45B7D1"),
            ("书籍", "book", "#96CEB4"),
            ("日用品", "house", "#FFEAA7")
        ]
        
        var createdCategories: [Category] = []
        
        for (index, (name, icon, color)) in categories.enumerated() {
            let category = Category(context: context)
            category.id = UUID()
            category.name = name
            category.icon = icon
            category.color = color
            category.sortOrder = Int32(index)
            category.createdAt = Date()
            category.updatedAt = Date()
            category.user = user
            
            createdCategories.append(category)
        }
        
        // 创建物品
        let items = [
            ("苹果", createdCategories[0], "新鲜苹果", 5, "个", 12.5),
            ("白T恤", createdCategories[1], "纯棉白色T恤", 2, "件", 89.0),
            ("iPhone", createdCategories[2], "iPhone 15 Pro", 1, "台", 7999.0),
            ("Swift编程指南", createdCategories[3], "iOS开发必备", 1, "本", 68.0),
            ("洗发水", createdCategories[4], "温和洗发水", 1, "瓶", 25.0)
        ]
        
        for (name, category, notes, quantity, unit, price) in items {
            let item = Item(context: context)
            item.id = UUID()
            item.name = name
            item.notes = notes
            item.quantity = Int32(quantity)
            item.unit = unit
            item.price = NSDecimalNumber(value: price)
            item.status = "active"
            item.createdAt = Date()
            item.updatedAt = Date()
            item.purchaseDate = Date().addingTimeInterval(-TimeInterval.random(in: 0...2592000)) // 随机过去30天内
            item.category = category
            item.user = user
            item.location = ["客厅", "卧室", "厨房", "书房", "卫生间"].randomElement()
        }
        
        // 保存上下文
        do {
            try context.save()
        } catch {
            print("Failed to save preview data: \(error)")
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let coreDataSaveError = Notification.Name("coreDataSaveError")
}

// MARK: - Core Data Extensions

extension NSManagedObjectContext {
    func saveIfNeeded() {
        guard hasChanges else { return }
        
        do {
            try save()
        } catch {
            print("Failed to save context: \(error)")
            rollback()
        }
    }
}

extension NSPredicate {
    static func user(_ user: User) -> NSPredicate {
        NSPredicate(format: "user == %@", user)
    }
    
    static func notDeleted() -> NSPredicate {
        NSPredicate(format: "isMarkedDeleted == NO")
    }
    
    static func active() -> NSPredicate {
        NSPredicate(format: "status == %@", "active")
    }
}