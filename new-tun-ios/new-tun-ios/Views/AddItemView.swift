//
//  AddItemView.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import SwiftUI
import CoreData
import PhotosUI
import Combine

struct AddItemView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var itemService: ItemService
    @EnvironmentObject private var aiService: AIService
    
    @State private var name = ""
    @State private var description = ""
    @State private var selectedCategory: Category?
    @State private var selectedLocation: Location?
    @State private var quantity: Int = 1
    @State private var purchasePrice: Double = 0.0
    @State private var purchaseDate = Date()
    @State private var expiryDate: Date?
    @State private var hasExpiryDate = false
    @State private var selectedImage: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var imageURL: String?
    
    @State private var showingImagePicker = false
    @State private var showingAIRecognition = false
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
    
    var body: some View {
        NavigationView {
            Form {
                // 图片选择区域
                Section("物品图片") {
                    VStack {
                        if let imageData = imageData, let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 200)
                                .clipped()
                                .cornerRadius(12)
                        } else {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(.systemGray6))
                                .frame(height: 200)
                                .overlay {
                                    VStack(spacing: 12) {
                                        Image(systemName: "photo")
                                            .font(.system(size: 40))
                                            .foregroundColor(.secondary)
                                        Text("添加图片")
                                            .foregroundColor(.secondary)
                                    }
                                }
                        }
                        
                        HStack(spacing: 16) {
                            Button("选择图片") {
                                showingImagePicker = true
                            }
                            .buttonStyle(.bordered)
                            
                            Button("AI识别") {
                                showingAIRecognition = true
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(imageData == nil)
                        }
                    }
                }
                
                // 基本信息
                Section("基本信息") {
                    TextField("物品名称", text: $name)
                    TextField("描述（可选）", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                // 分类和位置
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
                
                // 数量和价格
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
                
                // 日期信息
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
            .navigationTitle("添加物品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        saveItem()
                    }
                    .disabled(!isFormValid || isLoading)
                }
            }
            .photosPicker(isPresented: $showingImagePicker, selection: $selectedImage, matching: .images)
            .onChange(of: selectedImage) { newItem in
                loadImage(from: newItem)
            }
            .sheet(isPresented: $showingAIRecognition) {
                AIRecognitionView(imageData: imageData) { result in
                    applyAIRecognitionResult(result)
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
    
    private func loadImage(from item: PhotosPickerItem?) {
        guard let item = item else { return }
        
        item.loadTransferable(type: Data.self) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let data):
                    self.imageData = data
                case .failure(let error):
                    print("加载图片失败: \(error.localizedDescription)")
                    self.alertMessage = "加载图片失败"
                    self.showingAlert = true
                }
            }
        }
    }
    
    private func applyAIRecognitionResult(_ result: AIRecognitionResult) {
        name = result.name
        description = result.description
        
        // 尝试匹配分类
        if let categoryName = result.category {
            selectedCategory = categories.first { $0.name?.localizedCaseInsensitiveContains(categoryName) == true }
        }
        
        // 设置价格
        if let price = result.estimatedPrice {
            purchasePrice = price
        }
    }
    
    private func saveItem() {
        isLoading = true
        
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 直接调用itemService.createItem方法
        itemService.createItem(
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

// MARK: - AI识别结果结构
struct AIRecognitionResult {
    let name: String
    let description: String
    let category: String?
    let estimatedPrice: Double?
}

// MARK: - AI识别视图
struct AIRecognitionView: View {
    let imageData: Data?
    let onResult: (AIRecognitionResult) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var aiService: AIService
    @State private var isLoading = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if let imageData = imageData, let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 300)
                        .cornerRadius(12)
                }
                
                Text("AI将分析图片中的物品信息")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                
                Text("包括物品名称、描述、分类和估价等")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                Button(action: performRecognition) {
                    HStack {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.8)
                        }
                        Text(isLoading ? "识别中..." : "开始识别")
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(isLoading || imageData == nil)
                .padding(.horizontal)
                
                Spacer()
            }
            .padding()
            .navigationTitle("AI识别")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("取消") {
                        dismiss()
                    }
                }
            }
            .alert("提示", isPresented: $showingAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private func performRecognition() {
        guard let imageData = imageData else { return }
        
        isLoading = true
        
        guard let uiImage = UIImage(data: imageData) else {
            alertMessage = "无法处理图片数据"
            showingAlert = true
            isLoading = false
            return
        }
        
        aiService.recognizeItem(from: uiImage)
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
                receiveValue: { response in
                    DispatchQueue.main.async {
                        self.isLoading = false
                        
                        let result = AIRecognitionResult(
                            name: response.name,
                            description: response.description,
                            category: response.category,
                            estimatedPrice: response.estimatedPrice
                        )
                        
                        self.onResult(result)
                        self.dismiss()
                    }
                }
            )
            .store(in: &cancellables)
    }
}

// MARK: - 预览
struct AddItemView_Previews: PreviewProvider {
    static var previews: some View {
        AddItemView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
            .environmentObject(ItemService.shared)
            .environmentObject(AIService.shared)
    }
}