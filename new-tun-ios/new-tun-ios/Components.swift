//
//  Components.swift
//  new-tun-ios
//
//  UI组件库
//

import SwiftUI
import CoreData

// MARK: - Demo Item Model
struct DemoItem {
    let name: String
    let description: String
    let category: String
    let quantity: Int
    let location: String
    let expiryDate: Date?
    
    var isExpiringSoon: Bool {
        guard let expiryDate = expiryDate else { return false }
        let daysUntilExpiry = Calendar.current.dateComponents([.day], from: Date(), to: expiryDate).day ?? 0
        return daysUntilExpiry <= 7
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Expiring Item Card
struct ExpiringItemCard: View {
    let item: DemoItem
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                Text(item.location)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                if let expiryDate = item.expiryDate {
                    Text(expiryDate.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundColor(.orange)
                        .fontWeight(.medium)
                }
                Text("即将过期")
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.2))
                    .foregroundColor(.orange)
                    .cornerRadius(4)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
        .padding(.horizontal)
    }
}

// MARK: - Item Card
struct ItemCard: View {
    let item: DemoItem
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                Text(item.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                HStack {
                    Text(item.category)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.2))
                        .foregroundColor(.blue)
                        .cornerRadius(4)
                    Text(item.location)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            VStack {
                Text("\(item.quantity)")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("数量")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
        .padding(.horizontal)
    }
}

// SearchBar已在HomeView.swift中定义

// CategoryChip已在HomeView.swift中定义

// MARK: - Item Row
struct ItemRow: View {
    let item: DemoItem
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                Text(item.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                HStack {
                    Text(item.category)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.2))
                        .foregroundColor(.blue)
                        .cornerRadius(4)
                    
                    Text(item.location)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if item.isExpiringSoon {
                        Text("即将过期")
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.2))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing) {
                Text("\(item.quantity)")
                    .font(.title3)
                    .fontWeight(.semibold)
                
                if let expiryDate = item.expiryDate {
                    Text(expiryDate.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Category Section
struct CategorySection: View {
    let title: String
    let count: Int
    let color: Color
    
    var body: some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
            
            Text(title)
                .font(.headline)
            
            Spacer()
            
            Text("\(count)")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
    }
}

// SettingRow已在SettingsView.swift中定义

// MARK: - Previews
#Preview("StatCard") {
    StatCard(title: "总物品", value: "12", color: .blue)
        .padding()
}

#Preview("ExpiringItemCard") {
    ExpiringItemCard(item: DemoItem(
        name: "牛奶",
        description: "全脂牛奶 1L",
        category: "食品",
        quantity: 2,
        location: "冰箱",
        expiryDate: Calendar.current.date(byAdding: .day, value: 2, to: Date())
    ))
}

#Preview("ItemCard") {
    ItemCard(item: DemoItem(
        name: "洗发水",
        description: "去屑洗发水 500ml",
        category: "日用品",
        quantity: 1,
        location: "浴室",
        expiryDate: nil
    ))
}