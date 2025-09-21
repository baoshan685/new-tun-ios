//
//  HomeView.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import SwiftUI
import CoreData
import Combine

struct HomeView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var authService: AuthService
    @EnvironmentObject private var itemService: ItemService
    @EnvironmentObject private var aiService: AIService
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Item.createdAt, ascending: false)],
        animation: .default)
    private var items: FetchedResults<Item>
    
    @State private var searchText = ""
    @State private var selectedCategory: Category?
    @State private var showingAddItem = false
    @State private var showingProfile = false
    @State private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // 搜索栏
                SearchBar(text: $searchText)
                    .padding(.horizontal)
                    .padding(.top, 8)
                
                // 分类筛选
                CategoryFilterView(selectedCategory: $selectedCategory)
                    .padding(.horizontal)
                
                // 物品列表
                if filteredItems.isEmpty {
                    EmptyStateView()
                } else {
                    ItemListView(items: filteredItems)
                }
                
                Spacer()
            }
            .navigationTitle("我的物品")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showingProfile = true }) {
                        Image(systemName: "person.circle")
                            .font(.title2)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddItem = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $showingAddItem) {
                AddItemView()
            }
            .sheet(isPresented: $showingProfile) {
                ProfileView()
            }
            .onAppear {
                loadItems()
            }
            .refreshable {
                loadItems()
            }
        }
    }
    
    // MARK: - 计算属性
    
    private var filteredItems: [Item] {
        var filtered = Array(items)
        
        // 按搜索文本筛选
        if !searchText.isEmpty {
            filtered = filtered.filter { item in
                item.name?.localizedCaseInsensitiveContains(searchText) == true ||
                item.itemDescription?.localizedCaseInsensitiveContains(searchText) == true
            }
        }
        
        // 按分类筛选
        if let selectedCategory = selectedCategory {
            filtered = filtered.filter { $0.category == selectedCategory }
        }
        
        return filtered
    }
    
    // MARK: - 方法
    
    private func loadItems() {
        itemService.loadItems()
    }
}

// MARK: - 搜索栏
struct SearchBar: View {
    @Binding var text: String
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            
            TextField("搜索物品...", text: $text)
                .textFieldStyle(PlainTextFieldStyle())
            
            if !text.isEmpty {
                Button(action: { text = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
}

// MARK: - 分类筛选视图
struct CategoryFilterView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var selectedCategory: Category?
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Category.name, ascending: true)],
        animation: .default)
    private var categories: FetchedResults<Category>
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // 全部分类按钮
                CategoryChip(
                    title: "全部",
                    isSelected: selectedCategory == nil
                ) {
                    selectedCategory = nil
                }
                
                // 分类按钮
                ForEach(categories, id: \.self) { category in
                    CategoryChip(
                        title: category.name ?? "未知分类",
                        isSelected: selectedCategory == category
                    ) {
                        selectedCategory = selectedCategory == category ? nil : category
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - 分类标签
struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemGray6))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
        }
    }
}

// MARK: - 物品列表视图
struct ItemListView: View {
    let items: [Item]
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(items, id: \.self) { item in
                    NavigationLink(destination: ItemDetailView(item: item)) {
                        ItemRowView(item: item)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }
}

// MARK: - 物品行视图
struct ItemRowView: View {
    let item: Item
    
    var body: some View {
        HStack(spacing: 12) {
            // 物品图片
            AsyncImage(url: URL(string: item.imageUrl ?? "")) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Image(systemName: "photo")
                    .foregroundColor(.secondary)
                    .font(.title2)
            }
            .frame(width: 60, height: 60)
            .background(Color(.systemGray6))
            .cornerRadius(8)
            
            // 物品信息
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name ?? "未知物品")
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                if let description = item.itemDescription, !description.isEmpty {
                    Text(description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                HStack {
                    if let category = item.category?.name {
                        Text(category)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                    
                    if let location = item.location?.name {
                        Text(location)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.1))
                            .foregroundColor(.green)
                            .cornerRadius(4)
                    }
                    
                    Spacer()
                    
                    if item.quantity > 0 {
                        Text("×\(item.quantity)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            // 箭头
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// MARK: - 空状态视图
struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "tray")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("还没有物品")
                .font(.title2)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Text("点击右上角的 + 按钮添加第一个物品")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}

// MARK: - 预览
struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        HomeView()
            .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
            .environmentObject(AuthService.shared)
            .environmentObject(ItemService.shared)
            .environmentObject(AIService.shared)
    }
}