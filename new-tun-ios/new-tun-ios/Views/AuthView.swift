//
//  AuthView.swift
//  new-tun-ios
//
//  Created by Trae AI on 2024/01/15.
//

import SwiftUI
import Combine

struct AuthView: View {
    @EnvironmentObject private var authService: AuthService
    @State private var isLoginMode = true
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var nickname = ""
    @State private var phone = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    // Logo和标题
                    VStack(spacing: 16) {
                        Image(systemName: "house.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        Text("家庭物品整理")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text(isLoginMode ? "欢迎回来" : "创建新账户")
                            .font(.title2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 40)
                    
                    // 表单
                    VStack(spacing: 20) {
                        // 邮箱输入
                        VStack(alignment: .leading, spacing: 8) {
                            Text("邮箱")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            TextField("请输入邮箱地址", text: $email)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                        }
                        
                        // 密码输入
                        VStack(alignment: .leading, spacing: 8) {
                            Text("密码")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            SecureField("请输入密码", text: $password)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        // 注册模式的额外字段
                        if !isLoginMode {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("确认密码")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                SecureField("请再次输入密码", text: $confirmPassword)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("昵称")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                TextField("请输入昵称", text: $nickname)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("手机号（可选）")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                TextField("请输入手机号", text: $phone)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .keyboardType(.phonePad)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    // 操作按钮
                    VStack(spacing: 16) {
                        Button(action: performAuth) {
                            HStack {
                                if authService.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.8)
                                } else {
                                    Text(isLoginMode ? "登录" : "注册")
                                        .fontWeight(.semibold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(isFormValid ? Color.blue : Color.gray)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .disabled(!isFormValid || authService.isLoading)
                        
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                isLoginMode.toggle()
                                clearForm()
                            }
                        }) {
                            Text(isLoginMode ? "还没有账户？点击注册" : "已有账户？点击登录")
                                .foregroundColor(.blue)
                                .font(.body)
                        }
                        .disabled(authService.isLoading)
                    }
                    .padding(.horizontal, 20)
                    
                    Spacer(minLength: 40)
                }
            }
            .navigationBarHidden(true)
        }
        .alert("提示", isPresented: $showingAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .onReceive(authService.$errorMessage) { errorMessage in
            if let error = errorMessage {
                alertMessage = error
                showingAlert = true
            }
        }
    }
    
    // MARK: - 计算属性
    
    private var isFormValid: Bool {
        let emailValid = !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                        email.contains("@") && email.contains(".")
        let passwordValid = password.count >= 6
        
        if isLoginMode {
            return emailValid && passwordValid
        } else {
            let confirmPasswordValid = password == confirmPassword
            let nicknameValid = !nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            return emailValid && passwordValid && confirmPasswordValid && nicknameValid
        }
    }
    
    // MARK: - 方法
    
    private func performAuth() {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if isLoginMode {
            authService.login(email: trimmedEmail, password: password)
                .sink(
                    receiveCompletion: { completion in
                        if case .failure(let error) = completion {
                            alertMessage = error.localizedDescription
                            showingAlert = true
                        }
                    },
                    receiveValue: { _ in
                        // 登录成功，AuthService会自动更新isAuthenticated状态
                    }
                )
                .store(in: &cancellables)
        } else {
            authService.register(
                email: trimmedEmail,
                password: password,
                nickname: trimmedNickname,
                phone: trimmedPhone.isEmpty ? nil : trimmedPhone
            )
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        alertMessage = error.localizedDescription
                        showingAlert = true
                    }
                },
                receiveValue: { _ in
                    // 注册成功，AuthService会自动更新isAuthenticated状态
                }
            )
            .store(in: &cancellables)
        }
    }
    
    private func clearForm() {
        email = ""
        password = ""
        confirmPassword = ""
        nickname = ""
        phone = ""
    }
}

// MARK: - 预览
struct AuthView_Previews: PreviewProvider {
    static var previews: some View {
        AuthView()
            .environmentObject(AuthService.shared)
    }
}