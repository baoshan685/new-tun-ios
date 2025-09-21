//
//  ItemService.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import Foundation
import Combine
import CoreData

// MARK: - 物品相关模型
struct ItemRequest: Codable {
    let name: String
    let brand: String?
    let quantity: Int
    let unit: String
    let price: Double?
    let purchaseDate: String?
    let expiryDate: String?
    let categoryId: String?
    let locationId: String?
    let notes: String?
    let imageUrl: String?
    let barcode: String?
}

struct ItemResponse: Codable {
    let success: Bool
    let message: String
    let data: ItemData?
}

struct ItemData: Codable {
    let item: ItemInfo?
    let items: [ItemInfo]?
}

struct ItemInfo: Codable {
    let id: String
    let name: String
    let brand: String?
    let quantity: Int
    let unit: String
    let price: Double?
    let purchaseDate: String?
    let expiryDate: String?
    let categoryId: String?
    let locationId: String?
    let notes: String?
    let imageUrl: String?
    let barcode: String?
    let status: String
    let createdAt: String
    let updatedAt: String
}

struct ItemListRequest: Codable {
    let page: Int
    let limit: Int
    let categoryId: String?
    let locationId: String?
    let status: String?
    let search: String?
    let sortBy: String?
    let sortOrder: String?
}

// MARK: - 物品错误类型
enum ItemError: Error, LocalizedError {
    case networkError
    case serverError(String)
    case notFound
    case unauthorized
    case validationError(String)
    case coreDataError
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .networkError:
            return "网络连接失败"
        case .serverError(let message):
            return "服务器错误：\(message)"
        case .notFound:
            return "物品不存在"
        case .unauthorized:
            return "未授权访问"
        case .validationError(let message):
            return "数据验证失败：\(message)"
        case .coreDataError:
            return "本地数据库错误"
        case .unknown:
            return "未知错误"
        }
    }
}

// MARK: - 物品服务
class ItemService: ObservableObject {
    static let shared = ItemService()
    
    @Published var items: [Item] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let baseURL = "https://api.example.com" // 替换为实际API地址
    private let persistenceController = PersistenceController.shared
    private let authService = AuthService.shared
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        loadLocalItems()
    }
    
    // MARK: - 公共方法
    
    func loadItems(categoryId: String? = nil, locationId: String? = nil, search: String? = nil) {
        isLoading = true
        errorMessage = nil
        
        // 先加载本地数据
        loadLocalItems(categoryId: categoryId, locationId: locationId, search: search)
        
        // 然后同步远程数据
        syncWithServer(categoryId: categoryId, locationId: locationId, search: search)
    }
    
    func createItem(name: String, brand: String? = nil, quantity: Int = 1, unit: String = "个", 
                   price: Double? = nil, purchaseDate: Date? = nil, expiryDate: Date? = nil,
                   category: Category? = nil, location: Location? = nil, notes: String? = nil,
                   imageUrl: String? = nil, barcode: String? = nil) -> AnyPublisher<Item, ItemError> {
        
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return Fail(error: ItemError.validationError("物品名称不能为空"))
                .eraseToAnyPublisher()
        }
        
        guard let user = getCurrentUser() else {
            return Fail(error: ItemError.unauthorized)
                .eraseToAnyPublisher()
        }
        
        isLoading = true
        errorMessage = nil
        
        // 创建本地物品
        let localItem = createLocalItem(
            user: user, name: name, brand: brand, quantity: quantity, unit: unit,
            price: price, purchaseDate: purchaseDate, expiryDate: expiryDate,
            category: category, location: location, notes: notes,
            imageUrl: imageUrl, barcode: barcode
        )
        
        // 同步到服务器
        return syncItemToServer(localItem)
            .handleEvents(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            )
            .eraseToAnyPublisher()
    }
    
    func updateItem(_ item: Item, name: String? = nil, brand: String? = nil, quantity: Int? = nil,
                   unit: String? = nil, price: Double? = nil, purchaseDate: Date? = nil,
                   expiryDate: Date? = nil, category: Category? = nil, location: Location? = nil,
                   notes: String? = nil, imageUrl: String? = nil, barcode: String? = nil) -> AnyPublisher<Item, ItemError> {
        
        isLoading = true
        errorMessage = nil
        
        // 更新本地数据
        updateLocalItem(
            item, name: name, brand: brand, quantity: quantity, unit: unit,
            price: price, purchaseDate: purchaseDate, expiryDate: expiryDate,
            category: category, location: location, notes: notes,
            imageUrl: imageUrl, barcode: barcode
        )
        
        // 同步到服务器
        return syncItemToServer(item)
            .handleEvents(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            )
            .eraseToAnyPublisher()
    }
    
    func deleteItem(_ item: Item) -> AnyPublisher<Void, ItemError> {
        isLoading = true
        errorMessage = nil
        
        guard let itemId = item.id?.uuidString else {
            return Fail(error: ItemError.validationError("物品ID无效"))
                .eraseToAnyPublisher()
        }
        
        // 先从服务器删除
        return deleteItemFromServer(itemId: itemId)
            .handleEvents(
                receiveOutput: { [weak self] _ in
                    // 删除本地数据
                    self?.persistenceController.deleteItem(item)
                    self?.loadLocalItems()
                },
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            )
            .eraseToAnyPublisher()
    }
    
    func getExpiringItems(days: Int = 7) -> [Item] {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<Item> = Item.fetchRequest()
        
        let calendar = Calendar.current
        let endDate = calendar.date(byAdding: .day, value: days, to: Date()) ?? Date()
        
        request.predicate = NSPredicate(
            format: "expiryDate != nil AND expiryDate <= %@ AND status == %@",
            endDate as NSDate, "normal"
        )
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Item.expiryDate, ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("获取即将过期物品失败: \(error)")
            return []
        }
    }
    
    func getLowStockItems(threshold: Int = 2) -> [Item] {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<Item> = Item.fetchRequest()
        
        request.predicate = NSPredicate(
            format: "quantity <= %d AND status == %@",
            threshold, "normal"
        )
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Item.quantity, ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("获取库存不足物品失败: \(error)")
            return []
        }
    }
    
    func searchItems(query: String) -> [Item] {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<Item> = Item.fetchRequest()
        
        request.predicate = NSPredicate(
            format: "(name CONTAINS[cd] %@ OR brand CONTAINS[cd] %@ OR notes CONTAINS[cd] %@) AND status == %@",
            query, query, query, "normal"
        )
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Item.updatedAt, ascending: false)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("搜索物品失败: \(error)")
            return []
        }
    }
    
    // MARK: - 私有方法
    
    private func getCurrentUser() -> User? {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<User> = User.fetchRequest()
        request.fetchLimit = 1
        
        do {
            return try context.fetch(request).first
        } catch {
            return nil
        }
    }
    
    private func loadLocalItems(categoryId: String? = nil, locationId: String? = nil, search: String? = nil) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<Item> = Item.fetchRequest()
        
        var predicates: [NSPredicate] = [NSPredicate(format: "status == %@", "normal")]
        
        if let categoryId = categoryId, let uuid = UUID(uuidString: categoryId) {
            predicates.append(NSPredicate(format: "category.id == %@", uuid as CVarArg))
        }
        
        if let locationId = locationId, let uuid = UUID(uuidString: locationId) {
            predicates.append(NSPredicate(format: "location.id == %@", uuid as CVarArg))
        }
        
        if let search = search, !search.isEmpty {
            predicates.append(NSPredicate(
                format: "name CONTAINS[cd] %@ OR brand CONTAINS[cd] %@ OR notes CONTAINS[cd] %@",
                search, search, search
            ))
        }
        
        request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Item.updatedAt, ascending: false)]
        
        do {
            let fetchedItems = try context.fetch(request)
            DispatchQueue.main.async {
                self.items = fetchedItems
            }
        } catch {
            print("加载本地物品失败: \(error)")
            DispatchQueue.main.async {
                self.errorMessage = "加载本地数据失败"
            }
        }
    }
    
    private func createLocalItem(user: User, name: String, brand: String?, quantity: Int, unit: String,
                                price: Double?, purchaseDate: Date?, expiryDate: Date?,
                                category: Category?, location: Location?, notes: String?,
                                imageUrl: String?, barcode: String?) -> Item {
        
        let context = persistenceController.container.viewContext
        let item = Item(context: context)
        
        item.id = UUID()
        item.name = name
        item.brand = brand
        item.quantity = Int32(quantity)
        item.unit = unit
        item.price = price != nil ? NSDecimalNumber(value: price!) : nil
        item.purchaseDate = purchaseDate
        item.expiryDate = expiryDate
        item.itemDescription = notes
        item.imageUrl = imageUrl
        item.barcode = barcode
        item.status = "normal"
        item.createdAt = Date()
        item.updatedAt = Date()
        item.syncedAt = nil // 标记为未同步
        item.user = user
        item.category = category
        item.location = location
        
        persistenceController.save()
        loadLocalItems()
        
        return item
    }
    
    private func updateLocalItem(_ item: Item, name: String?, brand: String?, quantity: Int?,
                                unit: String?, price: Double?, purchaseDate: Date?,
                                expiryDate: Date?, category: Category?, location: Location?,
                                notes: String?, imageUrl: String?, barcode: String?) {
        
        if let name = name { item.name = name }
        if let brand = brand { item.brand = brand }
        if let quantity = quantity { item.quantity = Int32(quantity) }
        if let unit = unit { item.unit = unit }
        if let price = price { item.price = NSDecimalNumber(value: price) }
        if let purchaseDate = purchaseDate { item.purchaseDate = purchaseDate }
        if let expiryDate = expiryDate { item.expiryDate = expiryDate }
        if let category = category { item.category = category }
        if let location = location { item.location = location }
        if let notes = notes { item.itemDescription = notes }
        if let imageUrl = imageUrl { item.imageUrl = imageUrl }
        if let barcode = barcode { item.barcode = barcode }
        
        item.updatedAt = Date()
        item.syncedAt = nil // 标记为未同步
        
        persistenceController.save()
        loadLocalItems()
    }
    
    private func syncWithServer(categoryId: String? = nil, locationId: String? = nil, search: String? = nil) {
        guard authService.isAuthenticated else {
            isLoading = false
            return
        }
        
        let request = ItemListRequest(
            page: 1,
            limit: 100,
            categoryId: categoryId,
            locationId: locationId,
            status: "normal",
            search: search,
            sortBy: "updatedAt",
            sortOrder: "desc"
        )
        
        performAuthenticatedRequest(endpoint: "/items", method: "GET", body: request)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        print("同步服务器数据失败: \(error)")
                    }
                },
                receiveValue: { [weak self] response in
                    // 处理服务器返回的数据
                    if let items = response.data?.items {
                        self?.updateLocalItemsFromServer(items)
                    }
                }
            )
            .store(in: &cancellables)
    }
    
    private func syncItemToServer(_ item: Item) -> AnyPublisher<Item, ItemError> {
        guard authService.isAuthenticated else {
            return Just(item)
                .setFailureType(to: ItemError.self)
                .eraseToAnyPublisher()
        }
        
        let dateFormatter = ISO8601DateFormatter()
        
        let request = ItemRequest(
            name: item.name ?? "",
            brand: item.brand,
            quantity: Int(item.quantity),
            unit: item.unit ?? "个",
            price: item.price?.doubleValue,
            purchaseDate: item.purchaseDate != nil ? dateFormatter.string(from: item.purchaseDate!) : nil,
            expiryDate: item.expiryDate != nil ? dateFormatter.string(from: item.expiryDate!) : nil,
            categoryId: item.category?.id?.uuidString,
            locationId: item.location?.id?.uuidString,
            notes: item.itemDescription,
            imageUrl: item.imageUrl,
            barcode: item.barcode
        )
        
        let endpoint = item.syncedAt == nil ? "/items" : "/items/\(item.id?.uuidString ?? "")"
        let method = item.syncedAt == nil ? "POST" : "PUT"
        
        return performAuthenticatedRequest(endpoint: endpoint, method: method, body: request)
            .map { [weak self] response in
                // 更新同步状态
                item.syncedAt = Date()
                self?.persistenceController.save()
                return item
            }
            .eraseToAnyPublisher()
    }
    
    private func deleteItemFromServer(itemId: String) -> AnyPublisher<Void, ItemError> {
        guard authService.isAuthenticated else {
            return Just(())
                .setFailureType(to: ItemError.self)
                .eraseToAnyPublisher()
        }
        
        return performAuthenticatedRequest(endpoint: "/items/\(itemId)", method: "DELETE", body: EmptyBody())
            .map { _ in () }
            .eraseToAnyPublisher()
    }
    
    private func updateLocalItemsFromServer(_ serverItems: [ItemInfo]) {
        // 这里可以实现更复杂的同步逻辑
        // 比如比较本地和服务器的更新时间，合并数据等
        print("从服务器更新了 \(serverItems.count) 个物品")
    }
    
    private func performAuthenticatedRequest<T: Codable>(endpoint: String, method: String, body: T) -> AnyPublisher<ItemResponse, ItemError> {
        guard let token = AuthService.shared.currentUser != nil ? "mock_token" : nil else {
            return Fail(error: ItemError.unauthorized)
                .eraseToAnyPublisher()
        }
        
        guard let url = URL(string: baseURL + endpoint) else {
            return Fail(error: ItemError.networkError)
                .eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        if !(body is EmptyBody) {
            do {
                request.httpBody = try JSONEncoder().encode(body)
            } catch {
                return Fail(error: ItemError.validationError("请求数据编码失败"))
                    .eraseToAnyPublisher()
            }
        }
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .map(\..data)
            .decode(type: ItemResponse.self, decoder: JSONDecoder())
            .mapError { error in
                if error is DecodingError {
                    return ItemError.serverError("数据解析失败")
                } else {
                    return ItemError.networkError
                }
            }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
}

// MARK: - 辅助结构
struct EmptyBody: Codable {}