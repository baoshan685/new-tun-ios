//
//  ProfileView.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import SwiftUI
import Combine

struct ProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var authService: AuthService
    @State private var showingLogoutAlert = false
    @State private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        NavigationView {
            List {
                // 用户信息区域
                Section {
                    HStack(spacing: 16) {
                        // 头像
                        Circle()
                            .fill(Color.blue.gradient)
                            .frame(width: 60, height: 60)
                            .overlay {
                                Text(userInitials)
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                            }
                        
                        // 用户信息
                        VStack(alignment: .leading, spacing: 4) {
                            Text(authService.currentUser?.nickname ?? "用户")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Text(authService.currentUser?.email ?? "")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            if let phone = authService.currentUser?.phone, !phone.isEmpty {
                                Text(phone)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }
                
                // 统计信息
                Section("统计信息") {
                    StatisticRow(title: "物品总数", value: "--", icon: "cube.box")
                    StatisticRow(title: "分类数量", value: "--", icon: "folder")
                    StatisticRow(title: "位置数量", value: "--", icon: "location")
                    StatisticRow(title: "即将过期", value: "--", icon: "clock.badge.exclamationmark")
                }
                
                // 应用设置
                Section("应用设置") {
                    NavigationLink(destination: SettingsView()) {
                        SettingRow(title: "通用设置", icon: "gear", color: .gray)
                    }
                    
                    NavigationLink(destination: CategoryManagementView()) {
                        SettingRow(title: "分类管理", icon: "folder.badge.plus", color: .blue)
                    }
                    
                    NavigationLink(destination: LocationManagementView()) {
                        SettingRow(title: "位置管理", icon: "location.circle", color: .green)
                    }
                    
                    NavigationLink(destination: ExpiryManagementView()) {
                        SettingRow(title: "过期提醒", icon: "bell", color: .orange)
                    }
                }
                
                // 数据管理
                Section("数据管理") {
                    NavigationLink(destination: DataExportView()) {
                        SettingRow(title: "数据导出", icon: "square.and.arrow.up", color: .purple)
                    }
                    
                    NavigationLink(destination: DataImportView()) {
                        SettingRow(title: "数据导入", icon: "square.and.arrow.down", color: .indigo)
                    }
                    
                    Button(action: {}) {
                        SettingRow(title: "数据同步", icon: "arrow.triangle.2.circlepath", color: .cyan)
                    }
                    .foregroundColor(.primary)
                }
                
                // 帮助与支持
                Section("帮助与支持") {
                    NavigationLink(destination: HelpView()) {
                        SettingRow(title: "使用帮助", icon: "questionmark.circle", color: .teal)
                    }
                    
                    NavigationLink(destination: AboutView()) {
                        SettingRow(title: "关于应用", icon: "info.circle", color: .mint)
                    }
                    
                    Button(action: {}) {
                        SettingRow(title: "意见反馈", icon: "envelope", color: .pink)
                    }
                    .foregroundColor(.primary)
                }
                
                // 账户操作
                Section {
                    Button(action: { showingLogoutAlert = true }) {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .foregroundColor(.red)
                            Text("退出登录")
                                .foregroundColor(.red)
                        }
                    }
                }
            }
            .navigationTitle("个人资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
            .alert("退出登录", isPresented: $showingLogoutAlert) {
                Button("取消", role: .cancel) { }
                Button("退出", role: .destructive) {
                    logout()
                }
            } message: {
                Text("确定要退出登录吗？")
            }
        }
    }
    
    // MARK: - 计算属性
    
    private var userInitials: String {
        guard let nickname = authService.currentUser?.nickname else { return "U" }
        let components = nickname.components(separatedBy: " ")
        if components.count >= 2 {
            let firstInitial = String(components[0].prefix(1))
            let lastInitial = String(components[1].prefix(1))
            return (firstInitial + lastInitial).uppercased()
        } else {
            return String(nickname.prefix(1)).uppercased()
        }
    }
    
    // MARK: - 方法
    
    private func logout() {
        Task {
            do {
                try await authService.logout()
                DispatchQueue.main.async {
                    dismiss()
                }
            } catch {
                print("退出登录失败: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - 统计信息行
struct StatisticRow: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)
            
            Text(title)
                .foregroundColor(.primary)
            
            Spacer()
            
            Text(value)
                .font(.headline)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - 设置行
struct SettingRow: View {
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 24)
            
            Text(title)
                .foregroundColor(.primary)
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
    }
}

// MARK: - 占位符视图
struct SettingsView: View {
    var body: some View {
        Text("通用设置")
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct CategoryManagementView: View {
    var body: some View {
        Text("分类管理")
            .navigationTitle("分类管理")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct LocationManagementView: View {
    var body: some View {
        Text("位置管理")
            .navigationTitle("位置管理")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct ExpiryManagementView: View {
    var body: some View {
        Text("过期提醒")
            .navigationTitle("过期提醒")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct DataExportView: View {
    var body: some View {
        Text("数据导出")
            .navigationTitle("数据导出")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct DataImportView: View {
    var body: some View {
        Text("数据导入")
            .navigationTitle("数据导入")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct HelpView: View {
    var body: some View {
        Text("使用帮助")
            .navigationTitle("帮助")
            .navigationBarTitleDisplayMode(.inline)
    }
}

struct AboutView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "house.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            Text("家庭物品整理")
                .font(.title)
                .fontWeight(.bold)
            
            Text("版本 1.0.0")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text("帮助您更好地管理家庭物品")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Spacer()
        }
        .padding()
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 预览
struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileView()
            .environmentObject(AuthService.shared)
    }
}