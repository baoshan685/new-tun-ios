//
//  PersistenceController.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import CoreData
import Foundation

class PersistenceController: ObservableObject {
    static let shared = PersistenceController()
    
    static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        // 创建预览数据
        let sampleUser = User(context: viewContext)
        sampleUser.id = UUID()
        sampleUser.email = "demo@example.com"
        sampleUser.nickname = "演示用户"
        sampleUser.createdAt = Date()
        sampleUser.updatedAt = Date()
        sampleUser.isPremium = false
        sampleUser.status = "active"
        
        let sampleCategory = Category(context: viewContext)
        sampleCategory.id = UUID()
        sampleCategory.name = "食品"
        sampleCategory.color = "#FF6B6B"
        sampleCategory.icon = "fork.knife"
        sampleCategory.isDefault = true
        sampleCategory.sortOrder = 0
        sampleCategory.createdAt = Date()
        sampleCategory.updatedAt = Date()
        sampleCategory.user = sampleUser
        
        let sampleLocation = Location(context: viewContext)
        sampleLocation.id = UUID()
        sampleLocation.name = "冰箱"
        sampleLocation.locationDescription = "厨房冰箱"
        sampleLocation.icon = "refrigerator"
        sampleLocation.color = "#4ECDC4"
        sampleLocation.sortOrder = 0
        sampleLocation.createdAt = Date()
        sampleLocation.updatedAt = Date()
        sampleLocation.user = sampleUser
        
        let sampleItem = Item(context: viewContext)
        sampleItem.id = UUID()
        sampleItem.name = "纯牛奶"
        sampleItem.brand = "蒙牛"
        sampleItem.quantity = 2
        sampleItem.unit = "盒"
        sampleItem.price = NSDecimalNumber(value: 12.8)
        sampleItem.purchaseDate = Calendar.current.date(byAdding: .day, value: -3, to: Date())
        sampleItem.expiryDate = Calendar.current.date(byAdding: .day, value: 4, to: Date())
        sampleItem.status = "normal"
        sampleItem.createdAt = Date()
        sampleItem.updatedAt = Date()
        sampleItem.syncedAt = Date()
        sampleItem.user = sampleUser
        sampleItem.category = sampleCategory
        sampleItem.location = sampleLocation
        
        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        
        return result
    }()
    
    let container: NSPersistentContainer
    
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "DataModel")
        
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
    
    func save() {
        let context = container.viewContext
        
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }
    
    // MARK: - 便捷方法
    
    func createUser(email: String, nickname: String, phone: String? = nil) -> User {
        let context = container.viewContext
        let user = User(context: context)
        user.id = UUID()
        user.email = email
        user.nickname = nickname
        user.phone = phone
        user.createdAt = Date()
        user.updatedAt = Date()
        user.isPremium = false
        user.status = "active"
        
        // 创建默认分类
        createDefaultCategories(for: user)
        
        // 创建默认位置
        createDefaultLocations(for: user)
        
        save()
        return user
    }
    
    private func createDefaultCategories(for user: User) {
        let defaultCategories = [
            ("食品", "#FF6B6B", "fork.knife"),
            ("饮料", "#4ECDC4", "cup.and.saucer"),
            ("日用品", "#45B7D1", "house"),
            ("药品", "#96CEB4", "cross.case"),
            ("其他", "#FFEAA7", "questionmark.folder")
        ]
        
        let context = container.viewContext
        for (index, (name, color, icon)) in defaultCategories.enumerated() {
            let category = Category(context: context)
            category.id = UUID()
            category.name = name
            category.color = color
            category.icon = icon
            category.isDefault = true
            category.sortOrder = Int32(index)
            category.createdAt = Date()
            category.updatedAt = Date()
            category.user = user
        }
    }
    
    private func createDefaultLocations(for user: User) {
        let defaultLocations = [
            ("冰箱", "厨房冰箱", "refrigerator", "#4ECDC4"),
            ("橱柜", "厨房橱柜", "cabinet", "#DDA0DD"),
            ("储物间", "家庭储物间", "archivebox", "#F4A460"),
            ("卧室", "主卧室", "bed.double", "#FFB6C1"),
            ("其他", "其他位置", "questionmark.square", "#D3D3D3")
        ]
        
        let context = container.viewContext
        for (index, (name, description, icon, color)) in defaultLocations.enumerated() {
            let location = Location(context: context)
            location.id = UUID()
            location.name = name
            location.locationDescription = description
            location.icon = icon
            location.color = color
            location.sortOrder = Int32(index)
            location.createdAt = Date()
            location.updatedAt = Date()
            location.user = user
        }
    }
    
    func createItem(for user: User, name: String, category: Category?, location: Location?) -> Item {
        let context = container.viewContext
        let item = Item(context: context)
        item.id = UUID()
        item.name = name
        item.quantity = 1
        item.unit = "个"
        item.status = "normal"
        item.createdAt = Date()
        item.updatedAt = Date()
        item.syncedAt = Date()
        item.user = user
        item.category = category
        item.location = location
        
        save()
        return item
    }
    
    func deleteItem(_ item: Item) {
        let context = container.viewContext
        context.delete(item)
        save()
    }
    
    func updateItem(_ item: Item) {
        item.updatedAt = Date()
        item.syncedAt = Date()
        save()
    }
}