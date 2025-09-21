//
//  ItemDetailView.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import SwiftUI
import CoreData
import Combine

struct ItemDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var itemService: ItemService
    
    @ObservedObject var item: Item
    @State private var showingEditView = false
    @State private var showingDeleteAlert = false
    @State private var isDeleting = false

    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 物品图片
                ItemImageView(imageURL: item.imageUrl)
                
                // 基本信息
                VStack(alignment: .leading, spacing: 16) {
                    // 标题和标签
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.name ?? "未知物品")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        HStack {
                            if let category = item.category?.name {
                                CategoryTag(name: category, color: .blue)
                            }
                            
                            if let location = item.location?.name {
                                CategoryTag(name: location, color: .green)
                            }
                            
                            Spacer()
                        }
                    }
                    
                    // 描述
                    if let description = item.itemDescription, !description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("描述")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Text(description)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    // 详细信息
                    VStack(alignment: .leading, spacing: 12) {
                        Text("详细信息")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        DetailRow(title: "数量", value: "\(item.quantity)")
                        
                        if let price = item.purchasePrice, price > 0 {
                            DetailRow(title: "购买价格", value: String(format: "¥%.2f", price))
                        }
                        
                        if let purchaseDate = item.purchaseDate {
                            DetailRow(title: "购买日期", value: DateFormatter.shortDate.string(from: purchaseDate))
                        }
                        
                        if let expiryDate = item.expiryDate {
                            let isExpired = expiryDate < Date()
                            DetailRow(
                                title: "过期日期",
                                value: DateFormatter.shortDate.string(from: expiryDate),
                                valueColor: isExpired ? .red : .primary
                            )
                            
                            if isExpired {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.red)
                                    Text("此物品已过期")
                                        .font(.caption)
                                        .foregroundColor(.red)
                                }
                            }
                        }
                        
                        if let createdAt = item.createdAt {
                            DetailRow(title: "添加时间", value: DateFormatter.full.string(from: createdAt))
                        }
                        
                        if let updatedAt = item.updatedAt, updatedAt != item.createdAt {
                            DetailRow(title: "更新时间", value: DateFormatter.full.string(from: updatedAt))
                        }
                    }
                    
                    // 操作按钮
                    VStack(spacing: 12) {
                        Button(action: { showingEditView = true }) {
                            HStack {
                                Image(systemName: "pencil")
                                Text("编辑物品")
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        
                        Button(action: { showingDeleteAlert = true }) {
                            HStack {
                                if isDeleting {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "trash")
                                    Text("删除物品")
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .disabled(isDeleting)
                    }
                }
                .padding(.horizontal)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("编辑") {
                    showingEditView = true
                }
            }
        }
        .sheet(isPresented: $showingEditView) {
            EditItemView(item: item)
        }
        .alert("删除物品", isPresented: $showingDeleteAlert) {
            Button("取消", role: .cancel) { }
            Button("删除", role: .destructive) {
                deleteItem()
            }
        } message: {
            Text("确定要删除这个物品吗？此操作无法撤销。")
        }
    }
    
    // MARK: - 方法
    
    private func deleteItem() {
        isDeleting = true
        
        // 直接删除物品，不需要获取ID
        
        itemService.deleteItem(item)
        isDeleting = false
        dismiss()
    }
}

// MARK: - 物品图片视图
struct ItemImageView: View {
    let imageURL: String?
    
    var body: some View {
        AsyncImage(url: URL(string: imageURL ?? "")) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            Rectangle()
                .fill(Color(.systemGray6))
                .overlay {
                    Image(systemName: "photo")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                }
        }
        .frame(height: 300)
        .clipped()
    }
}

// MARK: - 分类标签
struct CategoryTag: View {
    let name: String
    let color: Color
    
    var body: some View {
        Text(name)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color.opacity(0.1))
            .foregroundColor(color)
            .cornerRadius(16)
    }
}

// MARK: - 详情行
struct DetailRow: View {
    let title: String
    let value: String
    let valueColor: Color
    
    init(title: String, value: String, valueColor: Color = .primary) {
        self.title = title
        self.value = value
        self.valueColor = valueColor
    }
    
    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(valueColor)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - 编辑物品视图
struct EditItemView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var itemService: ItemService
    
    @ObservedObject var item: Item
    
    @State private var name: String
    @State private var description: String
    @State private var selectedCategory: Category?
    @State private var selectedLocation: Location?
    @State private var quantity: Int
    @State private var purchasePrice: Double
    @State private var purchaseDate: Date
    @State private var expiryDate: Date?
    @State private var hasExpiryDate: Bool
    
    @State private var isLoading = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var cancellables = Set<AnyCancellable>()

    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Category.name, ascending: true)],
        animation: .default)
    private var categories: FetchedResults<Category>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Location.name, ascending: true)],
        animation: .default)
    private var locations: FetchedResults<Location>
    
    init(item: Item) {
        self.item = item
        self._name = State(initialValue: item.name ?? "")
        self._description = State(initialValue: item.itemDescription ?? "")
        self._selectedCategory = State(initialValue: item.category)
        self._selectedLocation = State(initialValue: item.location)
        self._quantity = State(initialValue: Int(item.quantity))
        self._purchasePrice = State(initialValue: item.price?.doubleValue ?? 0.0)
        self._purchaseDate = State(initialValue: item.purchaseDate ?? Date())
        self._expiryDate = State(initialValue: item.expiryDate)
        self._hasExpiryDate = State(initialValue: item.expiryDate != nil)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("基本信息") {
                    TextField("物品名称", text: $name)
                    TextField("描述（可选）", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section("分类和位置") {
                    Picker("分类", selection: $selectedCategory) {
                        Text("选择分类").tag(nil as Category?)
                        ForEach(categories, id: \.self) { category in
                            Text(category.name ?? "未知分类").tag(category as Category?)
                        }
                    }
                    
                    Picker("位置", selection: $selectedLocation) {
                        Text("选择位置").tag(nil as Location?)
                        ForEach(locations, id: \.self) { location in
                            Text(location.name ?? "未知位置").tag(location as Location?)
                        }
                    }
                }
                
                Section("数量和价格") {
                    Stepper("数量: \(quantity)", value: $quantity, in: 1...999)
                    
                    HStack {
                        Text("购买价格")
                        Spacer()
                        TextField("0.00", value: $purchasePrice, format: .currency(code: "CNY"))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section("日期信息") {
                    DatePicker("购买日期", selection: $purchaseDate, displayedComponents: .date)
                    
                    Toggle("设置过期日期", isOn: $hasExpiryDate)
                    
                    if hasExpiryDate {
                        DatePicker("过期日期", selection: Binding(
                            get: { expiryDate ?? Date().addingTimeInterval(86400 * 30) },
                            set: { expiryDate = $0 }
                        ), displayedComponents: .date)
                    }
                }
            }
            .navigationTitle("编辑物品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        saveChanges()
                    }
                    .disabled(!isFormValid || isLoading)
                }
            }
            .alert("提示", isPresented: $showingAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
            .overlay {
                if isLoading {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .overlay {
                            ProgressView("保存中...")
                                .padding()
                                .background(Color(.systemBackground))
                                .cornerRadius(12)
                        }
                }
            }
        }
    }
    
    // MARK: - 计算属性
    
    private var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - 方法
    
    private func saveChanges() {
        isLoading = true
        
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 使用ItemService的updateItem方法直接更新
        itemService.updateItem(
            item,
            name: trimmedName,
            brand: nil,
            quantity: quantity,
            unit: "个",
            price: purchasePrice > 0 ? purchasePrice : nil,
            purchaseDate: purchaseDate,
            expiryDate: hasExpiryDate ? expiryDate : nil,
            category: selectedCategory,
            location: selectedLocation,
            notes: trimmedDescription.isEmpty ? nil : trimmedDescription,
            imageUrl: nil,
            barcode: nil
        )
        .sink(
            receiveCompletion: { completion in
                DispatchQueue.main.async {
                    self.isLoading = false
                    
                    if case .failure(let error) = completion {
                        self.alertMessage = error.localizedDescription
                        self.showingAlert = true
                    }
                }
            },
            receiveValue: { _ in
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.dismiss()
                }
            }
        )
        .store(in: &cancellables)
    }
}

// MARK: - 日期格式化器扩展
extension DateFormatter {
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()
    
    static let full: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

// MARK: - 预览
struct ItemDetailView_Previews: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext
        let item = Item(context: context)
        item.name = "示例物品"
        item.itemDescription = "这是一个示例物品的描述"
        item.quantity = 2
        item.price = NSDecimalNumber(value: 99.99)
        item.createdAt = Date()
        
        return NavigationView {
            ItemDetailView(item: item)
        }
        .environment(\.managedObjectContext, context)
        .environmentObject(ItemService.shared)
    }
}