# 家庭物品整理应用 (new-tun-ios)

一个基于SwiftUI的iOS家庭物品管理应用，支持AI识别、分类管理和智能统计功能。

## 技术架构

### 核心技术栈
- **Swift 5.9** + **SwiftUI 5.0**
- **最低支持**: iOS 15.0+
- **优化支持**: iOS 18.5 和 iPhone 16
- **本地存储**: Core Data
- **安全存储**: Keychain Services
- **网络请求**: URLSession + Alamofire
- **图像处理**: Vision Framework
- **UI框架**: SwiftUI + Combine

### 项目结构

```
new-tun-ios/
├── Models/                     # 数据模型
│   ├── DataModel.xcdatamodeld/ # Core Data模型
│   ├── Item.swift             # 物品实体
│   └── User.swift             # 用户实体
├── Services/                   # 服务层
│   ├── CoreDataManager.swift  # Core Data管理
│   ├── KeychainManager.swift  # Keychain安全存储
│   ├── NetworkManager.swift   # 网络请求管理
│   └── VisionManager.swift    # Vision图像识别
├── ViewModels/                 # 视图模型
│   ├── AuthenticationViewModel.swift # 认证视图模型
│   └── ItemViewModel.swift    # 物品管理视图模型
├── Views/                      # 视图层
│   ├── Authentication/        # 认证相关视图
│   │   ├── LoginView.swift
│   │   ├── RegisterView.swift
│   │   └── ForgotPasswordView.swift
│   ├── Home/                  # 主页视图
│   │   └── HomeView.swift
│   ├── Items/                 # 物品管理视图
│   │   ├── AddItemView.swift
│   │   ├── ItemDetailView.swift
│   │   └── ItemsListView.swift
│   ├── Camera/                # 相机识别视图
│   │   └── CameraView.swift
│   ├── Statistics/            # 统计分析视图
│   │   └── StatisticsView.swift
│   ├── Profile/               # 个人资料视图
│   │   └── ProfileView.swift
│   └── MainTabView.swift      # 主标签导航
├── Assets.xcassets/           # 资源文件
├── Info.plist                # 应用配置
└── new_tun_iosApp.swift      # 应用入口
```

## 核心功能模块

### 1. 用户认证系统
- 用户注册/登录
- 密码重置
- Keychain安全存储
- 生物识别支持

### 2. 物品管理
- 物品添加/编辑/删除
- 分类管理
- 状态跟踪
- 搜索和过滤

### 3. AI识别功能
- 相机拍照识别
- Vision框架文本识别
- 物体分类识别
- 条形码扫描

### 4. 数据统计
- 物品数量统计
- 分类分布图表
- 状态分析
- 使用趋势

### 5. 数据同步
- 本地Core Data存储
- 云端数据同步
- 离线模式支持

## 权限配置

应用需要以下权限：
- **相机访问**: 拍摄物品照片
- **相册访问**: 选择和保存照片
- **网络访问**: 数据同步和AI识别

## 开发环境要求

- Xcode 15.0+
- iOS 15.0+ 模拟器或真机
- Swift 5.9+
- macOS 14.0+

## 安装和运行

1. 克隆项目到本地
2. 使用Xcode打开 `new-tun-ios.xcodeproj`
3. 选择目标设备或模拟器
4. 点击运行按钮或按 `Cmd+R`

## 主要特性

### 🎯 智能识别
- 基于Vision框架的图像识别
- 自动物品分类和标签
- 条形码扫描支持

### 📱 现代UI设计
- SwiftUI原生界面
- 支持深色模式
- 响应式布局设计
- iPhone 16优化

### 🔒 数据安全
- Keychain安全存储
- 本地数据加密
- 用户隐私保护

### 📊 数据分析
- 实时统计图表
- 分类趋势分析
- 使用习惯洞察

### 🔄 数据同步
- 云端备份
- 多设备同步
- 离线模式

## 版本信息

- **当前版本**: 1.0.0
- **最后更新**: 2025年9月21日
- **兼容性**: iOS 15.0+

## 开发团队

本项目基于技术架构文档开发，采用现代iOS开发最佳实践。

## 许可证

本项目仅供学习和开发使用。