// 页面导航功能
class AppNavigation {
    constructor() {
        this.currentPage = 'homePage';
        this.init();
    }

    init() {
        this.bindNavigation();
        this.bindInteractions();
        this.updateTime();
        this.startTimeUpdate();
    }

    // 绑定底部导航
    bindNavigation() {
        const navItems = document.querySelectorAll('.nav-item');
        navItems.forEach(item => {
            item.addEventListener('click', (e) => {
                const targetPage = item.dataset.page;
                this.navigateToPage(targetPage);
            });
        });

        // 绑定返回按钮
        const backBtn = document.querySelector('.back-btn');
        if (backBtn) {
            backBtn.addEventListener('click', () => {
                this.navigateToPage('homePage');
            });
        }
    }

    // 页面导航
    navigateToPage(pageId) {
        // 隐藏当前页面
        const currentPageElement = document.getElementById(this.currentPage);
        if (currentPageElement) {
            currentPageElement.classList.add('hidden');
        }

        // 显示目标页面
        const targetPageElement = document.getElementById(pageId);
        if (targetPageElement) {
            targetPageElement.classList.remove('hidden');
        }

        // 更新导航状态
        this.updateNavState(pageId);
        this.currentPage = pageId;

        // 页面特殊处理
        this.handlePageSpecialLogic(pageId);
    }

    // 更新导航状态
    updateNavState(activePageId) {
        const navItems = document.querySelectorAll('.nav-item');
        navItems.forEach(item => {
            if (item.dataset.page === activePageId) {
                item.classList.add('active');
            } else {
                item.classList.remove('active');
            }
        });
    }

    // 页面特殊逻辑处理
    handlePageSpecialLogic(pageId) {
        switch (pageId) {
            case 'addPage':
                this.initAddPageLogic();
                break;
            case 'analyticsPage':
                this.initAnalyticsPageLogic();
                break;
            default:
                break;
        }
    }

    // 添加页面逻辑
    initAddPageLogic() {
        // 主录入方式切换（实物录入 vs 订单录入）
        const methodBtns = document.querySelectorAll('.method-btn');
        methodBtns.forEach(btn => {
            btn.addEventListener('click', () => {
                methodBtns.forEach(b => b.classList.remove('active'));
                btn.classList.add('active');
                
                const method = btn.dataset.method;
                this.handleMainMethodChange(method);
            });
        });

        // 子录入方式切换
        const subMethodBtns = document.querySelectorAll('.sub-method-btn');
        subMethodBtns.forEach(btn => {
            btn.addEventListener('click', () => {
                const parentContainer = btn.closest('.sub-methods');
                const siblingBtns = parentContainer.querySelectorAll('.sub-method-btn');
                siblingBtns.forEach(b => b.classList.remove('active'));
                btn.classList.add('active');
                
                const subMethod = btn.dataset.submethod;
                this.handleSubMethodChange(subMethod);
            });
        });

        // 电商平台选择
        const platformBtns = document.querySelectorAll('.platform-btn');
        platformBtns.forEach(btn => {
            btn.addEventListener('click', () => {
                const platform = btn.dataset.platform;
                this.handlePlatformSelection(platform);
            });
        });

        // 拍照功能
        const cameraBtn = document.querySelector('.camera-btn');
        const galleryBtn = document.querySelector('.gallery-btn');
        
        if (cameraBtn) {
            cameraBtn.addEventListener('click', () => {
                this.simulatePhotoCapture();
            });
        }
        
        if (galleryBtn) {
            galleryBtn.addEventListener('click', () => {
                this.simulateGallerySelection();
            });
        }
    }

    // 主录入方式变更处理
    handleMainMethodChange(method) {
        const physicalMethods = document.getElementById('physicalMethods');
        const orderMethods = document.getElementById('orderMethods');
        const platformSelection = document.getElementById('platformSelection');
        const cameraSection = document.getElementById('cameraSection');
        const recognitionResult = document.querySelector('.recognition-result');
        
        // 隐藏所有区域
        physicalMethods.classList.add('hidden');
        orderMethods.classList.add('hidden');
        platformSelection.classList.add('hidden');
        cameraSection.classList.add('hidden');
        recognitionResult.classList.add('hidden');
        
        switch (method) {
            case 'physical':
                physicalMethods.classList.remove('hidden');
                cameraSection.classList.remove('hidden');
                break;
            case 'order':
                orderMethods.classList.remove('hidden');
                cameraSection.classList.remove('hidden');
                break;
        }
    }

    // 子录入方式变更处理
    handleSubMethodChange(subMethod) {
        const platformSelection = document.getElementById('platformSelection');
        const cameraSection = document.getElementById('cameraSection');
        const recognitionResult = document.querySelector('.recognition-result');
        
        // 重置状态
        platformSelection.classList.add('hidden');
        cameraSection.classList.add('hidden');
        recognitionResult.classList.add('hidden');
        
        switch (subMethod) {
            case 'camera':
            case 'upload':
            case 'screenshot':
                cameraSection.classList.remove('hidden');
                this.updateCameraPlaceholder(subMethod);
                break;
            case 'import':
                platformSelection.classList.remove('hidden');
                break;
        }
    }

    // 更新拍照区域占位符
    updateCameraPlaceholder(subMethod) {
        const placeholder = document.querySelector('.camera-placeholder');
        const placeholderText = document.querySelector('.placeholder-text');
        
        switch (subMethod) {
            case 'camera':
                placeholderText.textContent = '点击拍照识别物品';
                break;
            case 'upload':
                placeholderText.textContent = '点击上传照片识别物品';
                break;
            case 'screenshot':
                placeholderText.textContent = '点击上传订单截图';
                break;
        }
    }

    // 电商平台选择处理
    handlePlatformSelection(platform) {
        const platformNames = {
            'taobao': '淘宝',
            'tmall': '天猫',
            'jd': '京东',
            'pdd': '拼多多'
        };
        
        this.showToast(`正在连接${platformNames[platform]}...`);
        
        // 模拟登录过程
        setTimeout(() => {
            this.showToast(`${platformNames[platform]}登录成功，正在获取订单...`);
            
            setTimeout(() => {
                this.simulateOrderImport(platform);
            }, 2000);
        }, 1500);
    }

    // 模拟订单导入
    simulateOrderImport(platform) {
        const cameraPlaceholder = document.querySelector('.camera-placeholder');
        cameraPlaceholder.innerHTML = `
            <div class="placeholder-icon">🔄</div>
            <div class="placeholder-text">正在从${this.getPlatformName(platform)}导入订单...</div>
        `;
        
        setTimeout(() => {
            cameraPlaceholder.innerHTML = `
                <div class="placeholder-icon">✅</div>
                <div class="placeholder-text">订单导入完成</div>
            `;
            
            setTimeout(() => {
                const platformSelection = document.getElementById('platformSelection');
                const recognitionResult = document.querySelector('.recognition-result');
                
                platformSelection.classList.add('hidden');
                recognitionResult.classList.remove('hidden');
                this.showOrderImportResult(platform);
                recognitionResult.scrollIntoView({ behavior: 'smooth' });
            }, 1000);
        }, 3000);
    }

    // 获取平台名称
    getPlatformName(platform) {
        const platformNames = {
            'taobao': '淘宝',
            'tmall': '天猫',
            'jd': '京东',
            'pdd': '拼多多'
        };
        return platformNames[platform] || platform;
    }

    // 模拟拍照
    simulatePhotoCapture() {
        const cameraPlaceholder = document.querySelector('.camera-placeholder');
        const currentMethod = this.getCurrentInputMethod();
        
        cameraPlaceholder.innerHTML = `
            <div class="placeholder-icon">📸</div>
            <div class="placeholder-text">正在识别...</div>
        `;
        
        setTimeout(() => {
            cameraPlaceholder.innerHTML = `
                <div class="placeholder-icon">✅</div>
                <div class="placeholder-text">识别完成</div>
            `;
            
            setTimeout(() => {
                this.showRecognitionResult(currentMethod);
            }, 1000);
        }, 2000);
    }

    // 模拟相册选择
    simulateGallerySelection() {
        const cameraPlaceholder = document.querySelector('.camera-placeholder');
        const currentMethod = this.getCurrentInputMethod();
        
        cameraPlaceholder.innerHTML = `
            <div class="placeholder-icon">🖼️</div>
            <div class="placeholder-text">正在处理图片...</div>
        `;
        
        setTimeout(() => {
            this.showRecognitionResult(currentMethod);
        }, 1500);
    }

    // 获取当前录入方式
    getCurrentInputMethod() {
        const activeMainMethod = document.querySelector('.method-btn.active')?.dataset.method;
        const activeSubMethod = document.querySelector('.sub-method-btn.active')?.dataset.submethod;
        
        return {
            main: activeMainMethod,
            sub: activeSubMethod
        };
    }

    // 显示识别结果
    showRecognitionResult(method) {
        const recognitionResult = document.querySelector('.recognition-result');
        recognitionResult.classList.remove('hidden');
        
        // 根据录入方式显示不同的结果
        if (method.main === 'physical') {
            this.showPhysicalRecognitionResult();
        } else if (method.main === 'order') {
            this.showOrderRecognitionResult();
        }
        
        // 滚动到结果区域
        recognitionResult.scrollIntoView({ behavior: 'smooth' });
    }

    // 显示实物识别结果
    showPhysicalRecognitionResult() {
        const resultForm = document.querySelector('.result-form');
        resultForm.innerHTML = `
            <div class="ai-recognition-header">
                <h3>🤖 豆包AI识别结果</h3>
                <span class="confidence-score">置信度: 95%</span>
            </div>
            <div class="form-group">
                <label>物品名称</label>
                <input type="text" value="苹果" class="form-input">
            </div>
            <div class="form-group">
                <label>类别</label>
                <select class="form-select">
                    <option selected>食品</option>
                    <option>饮料</option>
                    <option>日用品</option>
                    <option>药品</option>
                    <option>其他</option>
                </select>
            </div>
            <div class="form-group">
                <label>数量</label>
                <input type="number" value="5" class="form-input">
            </div>
            <div class="form-group">
                <label>建议存放位置</label>
                <select class="form-select">
                    <option selected>冰箱</option>
                    <option>橱柜</option>
                    <option>储物柜</option>
                    <option>卫生间</option>
                    <option>卧室</option>
                </select>
            </div>
            <div class="form-group">
                <label>预计保质期</label>
                <input type="date" value="2024-02-15" class="form-input">
            </div>
            <button class="save-btn">保存物品</button>
        `;
    }

    // 显示订单识别结果
    showOrderRecognitionResult() {
        const resultForm = document.querySelector('.result-form');
        resultForm.innerHTML = `
            <div class="ai-recognition-header">
                <h3>🤖 智谱GLM识别结果</h3>
                <span class="confidence-score">置信度: 92%</span>
            </div>
            <div class="order-items">
                <div class="order-item">
                    <div class="form-group">
                        <label>物品名称</label>
                        <input type="text" value="有机牛奶" class="form-input">
                    </div>
                    <div class="form-group">
                        <label>数量</label>
                        <input type="number" value="2" class="form-input">
                    </div>
                    <div class="form-group">
                        <label>类别</label>
                        <select class="form-select">
                            <option selected>饮料</option>
                            <option>食品</option>
                            <option>日用品</option>
                        </select>
                    </div>
                </div>
                <div class="order-item">
                    <div class="form-group">
                        <label>物品名称</label>
                        <input type="text" value="面包" class="form-input">
                    </div>
                    <div class="form-group">
                        <label>数量</label>
                        <input type="number" value="1" class="form-input">
                    </div>
                    <div class="form-group">
                        <label>类别</label>
                        <select class="form-select">
                            <option selected>食品</option>
                            <option>饮料</option>
                            <option>日用品</option>
                        </select>
                    </div>
                </div>
            </div>
            <button class="save-btn">批量保存物品</button>
        `;
    }

    // 显示订单导入结果
    showOrderImportResult(platform) {
        const resultForm = document.querySelector('.result-form');
        const platformNames = {
            'taobao': '淘宝',
            'tmall': '天猫',
            'jd': '京东',
            'pdd': '拼多多'
        };
        
        resultForm.innerHTML = `
            <div class="ai-recognition-header">
                <h3>🛒 ${platformNames[platform]}订单导入</h3>
                <span class="import-status">成功导入 3 个订单</span>
            </div>
            <div class="imported-orders">
                <div class="order-summary">
                    <h4>订单 #202401150001</h4>
                    <div class="order-items">
                        <div class="order-item">
                            <span class="item-name">iPhone 15 手机壳</span>
                            <span class="item-quantity">x1</span>
                        </div>
                        <div class="order-item">
                            <span class="item-name">钢化膜</span>
                            <span class="item-quantity">x2</span>
                        </div>
                    </div>
                </div>
                <div class="order-summary">
                    <h4>订单 #202401140002</h4>
                    <div class="order-items">
                        <div class="order-item">
                            <span class="item-name">洗发水</span>
                            <span class="item-quantity">x1</span>
                        </div>
                    </div>
                </div>
            </div>
            <button class="save-btn">确认导入所有物品</button>
        `;
    }

    // 显示订单录入表单
    showOrderInputForm() {
        const resultForm = document.querySelector('.result-form');
        resultForm.innerHTML = `
            <div class="form-group">
                <label>订单号</label>
                <input type="text" placeholder="请输入订单号" class="form-input">
            </div>
            <div class="form-group">
                <label>商家</label>
                <input type="text" placeholder="请输入商家名称" class="form-input">
            </div>
            <div class="form-group">
                <label>订单日期</label>
                <input type="date" class="form-input">
            </div>
            <button class="import-btn">导入订单信息</button>
        `;
    }

    // 显示手动录入表单
    showManualInputForm() {
        const resultForm = document.querySelector('.result-form');
        resultForm.innerHTML = `
            <div class="form-group">
                <label>物品名称</label>
                <input type="text" placeholder="请输入物品名称" class="form-input">
            </div>
            <div class="form-group">
                <label>类别</label>
                <select class="form-select">
                    <option>请选择类别</option>
                    <option>食品</option>
                    <option>饮料</option>
                    <option>日用品</option>
                    <option>药品</option>
                    <option>其他</option>
                </select>
            </div>
            <div class="form-group">
                <label>数量</label>
                <input type="number" placeholder="请输入数量" class="form-input">
            </div>
            <div class="form-group">
                <label>位置</label>
                <select class="form-select">
                    <option>请选择位置</option>
                    <option>冰箱</option>
                    <option>橱柜</option>
                    <option>储物柜</option>
                    <option>卫生间</option>
                    <option>卧室</option>
                </select>
            </div>
            <div class="form-group">
                <label>过期日期</label>
                <input type="date" class="form-input">
            </div>
        `;
    }

    // 统计页面逻辑
    initAnalyticsPageLogic() {
        // 时间筛选器
        const timeFilter = document.querySelector('.time-filter');
        if (timeFilter) {
            timeFilter.addEventListener('change', (e) => {
                this.updateChartData(e.target.value);
            });
        }

        // 模拟图表数据更新
        this.animateProgressBars();
    }

    // 更新图表数据
    updateChartData(timeRange) {
        const chartMock = document.querySelector('.chart-mock');
        chartMock.textContent = `📊 ${timeRange}数据图表`;
        
        // 重新动画化进度条
        this.animateProgressBars();
    }

    // 动画化进度条
    animateProgressBars() {
        const trendFills = document.querySelectorAll('.trend-fill');
        trendFills.forEach(fill => {
            const width = fill.style.width;
            fill.style.width = '0%';
            setTimeout(() => {
                fill.style.width = width;
            }, 300);
        });
    }

    // 绑定其他交互
    bindInteractions() {
        // 快速操作按钮
        this.bindQuickActions();
        
        // 搜索功能
        this.bindSearchFunction();
        
        // 筛选功能
        this.bindFilterFunction();
        
        // 物品卡片点击
        this.bindItemCardClicks();
        
        // 提醒项点击
        this.bindReminderClicks();
    }

    // 快速操作绑定
    bindQuickActions() {
        const actionBtns = document.querySelectorAll('.action-btn');
        actionBtns.forEach(btn => {
            btn.addEventListener('click', () => {
                const label = btn.querySelector('.action-label').textContent;
                this.handleQuickAction(label);
            });
        });
    }

    // 快速操作处理
    handleQuickAction(action) {
        switch (action) {
            case '拍照添加':
                this.navigateToPage('addPage');
                break;
            case '订单录入':
                this.navigateToPage('addPage');
                setTimeout(() => {
                    const orderBtn = document.querySelector('.method-btn:nth-child(2)');
                    if (orderBtn) orderBtn.click();
                }, 100);
                break;
            case '搜索物品':
                this.navigateToPage('itemsPage');
                setTimeout(() => {
                    const searchInput = document.querySelector('.search-input');
                    if (searchInput) searchInput.focus();
                }, 100);
                break;
            case '位置管理':
                this.showToast('位置管理功能开发中...');
                break;
        }
    }

    // 搜索功能
    bindSearchFunction() {
        const searchInput = document.querySelector('.search-input');
        if (searchInput) {
            searchInput.addEventListener('input', (e) => {
                this.filterItems(e.target.value);
            });
        }
    }

    // 筛选功能
    bindFilterFunction() {
        const filterTabs = document.querySelectorAll('.filter-tab');
        filterTabs.forEach(tab => {
            tab.addEventListener('click', () => {
                filterTabs.forEach(t => t.classList.remove('active'));
                tab.classList.add('active');
                
                const category = tab.textContent;
                this.filterItemsByCategory(category);
            });
        });
    }

    // 物品筛选
    filterItems(searchTerm) {
        const itemCards = document.querySelectorAll('.item-card');
        itemCards.forEach(card => {
            const itemName = card.querySelector('.item-name').textContent.toLowerCase();
            if (itemName.includes(searchTerm.toLowerCase())) {
                card.style.display = 'flex';
            } else {
                card.style.display = 'none';
            }
        });
    }

    // 按类别筛选
    filterItemsByCategory(category) {
        const itemCards = document.querySelectorAll('.item-card');
        itemCards.forEach(card => {
            if (category === '全部') {
                card.style.display = 'flex';
            } else {
                // 这里可以根据实际数据结构进行筛选
                card.style.display = 'flex';
            }
        });
    }

    // 物品卡片点击
    bindItemCardClicks() {
        const itemCards = document.querySelectorAll('.item-card');
        itemCards.forEach(card => {
            card.addEventListener('click', () => {
                const itemName = card.querySelector('.item-name').textContent;
                this.showItemDetail(itemName);
            });
        });
    }

    // 显示物品详情
    showItemDetail(itemName) {
        this.showToast(`查看 ${itemName} 详情`);
        // 这里可以实现物品详情页面
    }

    // 提醒项点击
    bindReminderClicks() {
        const reminderItems = document.querySelectorAll('.reminder-item');
        reminderItems.forEach(item => {
            item.addEventListener('click', () => {
                const title = item.querySelector('.reminder-title').textContent;
                this.handleReminderClick(title);
            });
        });
    }

    // 处理提醒点击
    handleReminderClick(title) {
        if (title.includes('过期')) {
            this.showToast('已标记为已处理');
        } else if (title.includes('库存')) {
            this.showToast('已添加到购物清单');
        }
    }

    // 更新时间
    updateTime() {
        const timeElement = document.querySelector('.time');
        if (timeElement) {
            const now = new Date();
            const hours = now.getHours().toString().padStart(2, '0');
            const minutes = now.getMinutes().toString().padStart(2, '0');
            timeElement.textContent = `${hours}:${minutes}`;
        }
    }

    // 开始时间更新
    startTimeUpdate() {
        setInterval(() => {
            this.updateTime();
        }, 60000); // 每分钟更新一次
    }

    // 显示提示信息
    showToast(message) {
        // 创建提示元素
        const toast = document.createElement('div');
        toast.className = 'toast';
        toast.textContent = message;
        toast.style.cssText = `
            position: fixed;
            top: 100px;
            left: 50%;
            transform: translateX(-50%);
            background: rgba(0, 0, 0, 0.8);
            color: white;
            padding: 12px 20px;
            border-radius: 20px;
            font-size: 14px;
            z-index: 1000;
            animation: fadeInOut 2s ease;
        `;

        // 添加动画样式
        const style = document.createElement('style');
        style.textContent = `
            @keyframes fadeInOut {
                0% { opacity: 0; transform: translateX(-50%) translateY(-10px); }
                20% { opacity: 1; transform: translateX(-50%) translateY(0); }
                80% { opacity: 1; transform: translateX(-50%) translateY(0); }
                100% { opacity: 0; transform: translateX(-50%) translateY(-10px); }
            }
        `;
        document.head.appendChild(style);
        document.body.appendChild(toast);

        // 2秒后移除
        setTimeout(() => {
            if (toast.parentNode) {
                toast.parentNode.removeChild(toast);
            }
            if (style.parentNode) {
                style.parentNode.removeChild(style);
            }
        }, 2000);
    }
}

// 页面加载完成后初始化应用
document.addEventListener('DOMContentLoaded', () => {
    new AppNavigation();
    
    // 添加一些动态效果
    addDynamicEffects();
});

// 添加动态效果
function addDynamicEffects() {
    // 为卡片添加悬停效果
    const cards = document.querySelectorAll('.overview-card, .reminder-item, .item-card, .stat-card');
    cards.forEach(card => {
        card.addEventListener('mouseenter', () => {
            card.style.transform = 'translateY(-2px)';
        });
        
        card.addEventListener('mouseleave', () => {
            card.style.transform = 'translateY(0)';
        });
    });
    
    // 为按钮添加点击效果
    const buttons = document.querySelectorAll('button, .nav-item');
    buttons.forEach(button => {
        button.addEventListener('click', () => {
            button.style.transform = 'scale(0.95)';
            setTimeout(() => {
                button.style.transform = 'scale(1)';
            }, 150);
        });
    });
    
    // 模拟数据更新
    simulateDataUpdates();
}

// 模拟数据更新
function simulateDataUpdates() {
    // 每30秒更新一次概览数据
    setInterval(() => {
        updateOverviewNumbers();
    }, 30000);
    
    // 每分钟添加新的提醒
    setInterval(() => {
        addNewReminder();
    }, 60000);
}

// 更新概览数字
function updateOverviewNumbers() {
    const numbers = document.querySelectorAll('.overview-number');
    numbers.forEach(number => {
        if (!number.classList.contains('warning') && !number.classList.contains('alert')) {
            const current = parseInt(number.textContent);
            const change = Math.floor(Math.random() * 3) - 1; // -1, 0, 或 1
            number.textContent = Math.max(0, current + change);
        }
    });
}

// 添加新提醒
function addNewReminder() {
    const reminderList = document.querySelector('.reminder-list');
    if (reminderList && reminderList.children.length < 5) {
        const reminders = [
            { icon: '🍞', title: '面包即将过期', subtitle: '3天后到期', time: '3天' },
            { icon: '🧻', title: '纸巾库存不足', subtitle: '仅剩2包', time: '低库存' },
            { icon: '🥚', title: '鸡蛋即将用完', subtitle: '仅剩3个', time: '低库存' }
        ];
        
        const randomReminder = reminders[Math.floor(Math.random() * reminders.length)];
        
        const reminderItem = document.createElement('div');
        reminderItem.className = 'reminder-item';
        reminderItem.innerHTML = `
            <div class="reminder-icon">${randomReminder.icon}</div>
            <div class="reminder-content">
                <div class="reminder-title">${randomReminder.title}</div>
                <div class="reminder-subtitle">${randomReminder.subtitle}</div>
            </div>
            <div class="reminder-time">${randomReminder.time}</div>
        `;
        
        reminderList.appendChild(reminderItem);
        
        // 绑定点击事件
        reminderItem.addEventListener('click', () => {
            reminderItem.style.opacity = '0.5';
            setTimeout(() => {
                if (reminderItem.parentNode) {
                    reminderItem.parentNode.removeChild(reminderItem);
                }
            }, 300);
        });
    }
}