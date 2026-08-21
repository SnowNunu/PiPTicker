import SwiftUI
import AVKit

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension Color {
    static var appBackground: Color {
        #if canImport(UIKit)
        return Color(UIColor.systemGroupedBackground)
        #elseif canImport(AppKit)
        return Color(NSColor.windowBackgroundColor)
        #else
        return Color.black
        #endif
    }
    
    static var appSecondaryBackground: Color {
        #if canImport(UIKit)
        return Color(UIColor.secondarySystemGroupedBackground)
        #elseif canImport(AppKit)
        return Color(NSColor.controlBackgroundColor)
        #else
        return Color(white: 0.15)
        #endif
    }
    
    static var appTertiaryBackground: Color {
        #if canImport(UIKit)
        return Color(UIColor.tertiarySystemGroupedBackground)
        #elseif canImport(AppKit)
        return Color(NSColor.underPageBackgroundColor)
        #else
        return Color(white: 0.2)
        #endif
    }
}

struct ContentView: View {
    @StateObject private var stockData = StockDataManager.shared
    @StateObject private var pipManager = PiPManager.shared
    @ObservedObject private var macWindowManager = MacFloatingWindowManager.shared
    
    @State private var isRedUpGreenDown: Bool = true
    @State private var autoPiP: Bool = true
    @State private var pipStockCount: Int = 4 // 支持 1 ~ 8 只自适应铺满
    @State private var showingAddStockSheet: Bool = false
    @State private var inputStockCode: String = ""
    @State private var addStockErrorMessage: String? = nil
    @State private var isAddingStock: Bool = false
    
    // 手势交互状态控制
    @State private var draggingStock: StockSymbol? = nil
    @State private var activeSwipedStockId: String? = nil
    
    var body: some View {
        #if os(macOS)
        ZStack {
            Color.appBackground
                .ignoresSafeArea()
            
            // Mac 桌面端原生优雅双栏宽屏布局（彻底消除左侧窄侧栏与右侧大黑边）
            ScrollView {
                VStack(spacing: 16) {
                    // Mac 顶部标题与快速刷新栏
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("PiPTicker · A股多股行情看板")
                                .font(.system(size: 20, weight: .bold))
                            Text("全局置顶 · 跨桌面独立悬浮 · 实时自选盯盘")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: {
                            stockData.fetchQuotes()
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.clockwise")
                                    .rotationEffect(.degrees(stockData.isUpdating ? 360 : 0))
                                    .animation(stockData.isUpdating ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: stockData.isUpdating)
                                Text("刷新行情")
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.appSecondaryBackground)
                            .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.bottom, 4)
                    
                    HStack(alignment: .top, spacing: 20) {
                        // 左侧栏：16:9 画中画预览、开启置顶悬浮窗按钮、偏好设置与贴士
                        VStack(spacing: 16) {
                            marketStatusBar
                            pipPreviewGridCard
                            pipControlButton
                            settingsSection
                            instructionSection
                        }
                        .frame(width: 380)
                        
                        // 右侧栏：全部自选股列表与管理
                        VStack(spacing: 16) {
                            watchlistSection
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(20)
            }
        }
        .onAppear {
            stockData.start()
        }
        .sheet(isPresented: $showingAddStockSheet) {
            addStockSheetView
        }
        #else
        NavigationView {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()
                    // 轻点全屏背景空白区域：退出左滑删除状态
                    .contentShape(Rectangle())
                    .onTapGesture {
                        dismissSwipedCard()
                    }
                
                ScrollView {
                    VStack(spacing: 16) {
                        // 1. 市场状态条
                        marketStatusBar
                        
                        // 2. 画中画 16:9 实时同款自适应全铺满预览卡片 (内嵌精确 16:9 PiP 锚点)
                        pipPreviewGridCard
                        
                        // 3. 画中画开启/关闭主按钮
                        pipControlButton
                        
                        // 4. 自选股票列表（长按拖拽松手即完成 + 左滑删除）
                        watchlistSection
                        
                        // 5. 偏好设置（1~8只切换、配色等）
                        settingsSection
                        
                        // 6. 使用说明
                        instructionSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                // 点击 ScrollView 内部空白区域也能触发左滑删除复位
                .simultaneousGesture(
                    TapGesture().onEnded {
                        if activeSwipedStockId != nil {
                            dismissSwipedCard()
                        }
                    }
                )
            }
            .navigationTitle("A股多股行情 · 悬浮窗")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button(action: {
                        stockData.fetchQuotes()
                    }) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .bold))
                            .rotationEffect(.degrees(stockData.isUpdating ? 360 : 0))
                            .animation(stockData.isUpdating ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: stockData.isUpdating)
                    }
                }
            }
            .onAppear {
                stockData.start()
                #if canImport(UIKit)
                pipManager.tickerViewController.displayCount = pipStockCount
                #endif
            }
            .sheet(isPresented: $showingAddStockSheet) {
                addStockSheetView
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        #endif
    }
    
    private func dismissSwipedCard() {
        if activeSwipedStockId != nil {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                activeSwipedStockId = nil
            }
        }
    }
    
    // MARK: - 市场状态栏
    private var marketStatusBar: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(marketDotColor)
                .frame(width: 8, height: 8)
            
            Text(stockData.isMockMode ? "模拟数据模式运行中" : "A股状态: \(stockData.marketStatusText)")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(formattedUpdateTime)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.appSecondaryBackground)
        .cornerRadius(10)
    }
    
    // MARK: - 画中画 16:9 实时同款自适应全铺满预览网格卡片
    private var pipPreviewGridCard: some View {
        let displayList = Array(stockData.watchlist.prefix(pipStockCount))
        let rowCounts = getRowDistribution(for: displayList.count)
        
        return VStack(spacing: 8) {
            HStack {
                Text("16:9 宽屏悬浮窗效果预览 (\(displayList.count)只自适应全铺满)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text("极宽满屏 · 解锁手机全宽")
                    .font(.caption2)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.12))
                    .cornerRadius(4)
            }
            .padding(.horizontal, 4)
            
            // 16:9 纯黑高对比度容器（精确 16:9 挂载源，杜绝双击裁剪与黑边）
            VStack(spacing: 6) {
                // 顶部状态微标
                HStack {
                    Text("● A股 \(stockData.marketStatusText)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(red: 0.95, green: 0.75, blue: 0.25))
                    Spacer()
                    Text(formattedUpdateTime)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(Color(white: 0.6))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color(white: 0.08))
                .cornerRadius(5)
                
                // 自适应多行铺满网格
                VStack(spacing: 4) {
                    var itemCursor = 0
                    ForEach(0..<rowCounts.count, id: \.self) { rowIndex in
                        let itemsInThisRow = rowCounts[rowIndex]
                        let startIndex = itemCursor
                        let endIndex = min(startIndex + itemsInThisRow, displayList.count)
                        let rowItems = Array(displayList[startIndex..<endIndex])
                        
                        HStack(spacing: 4) {
                            ForEach(rowItems) { symbol in
                                pipStockPreviewCell(symbol: symbol, totalCount: displayList.count)
                            }
                        }
                        .frame(maxHeight: .infinity)
                        .onAppear {
                            itemCursor = endIndex
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .padding(8)
            .background(Color.black)
            .cornerRadius(14)
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .background(
                PiPSourceAnchorView()
            )
            .shadow(color: Color.black.opacity(0.25), radius: 8, x: 0, y: 3)
        }
        .padding(10)
        .background(Color.appSecondaryBackground)
        .cornerRadius(18)
    }
    
    private func getRowDistribution(for count: Int) -> [Int] {
        switch max(1, count) {
        case 1: return [1]
        case 2: return [2]
        case 3: return [3]
        case 4: return [2, 2]
        case 5: return [3, 2]
        case 6: return [3, 3]
        case 7: return [4, 3]
        case 8: return [4, 4]
        default: return [2, 2]
        }
    }
    
    private func pipStockPreviewCell(symbol: StockSymbol, totalCount: Int) -> some View {
        let quote = stockData.quotes[symbol.fullCode] ?? StockQuote(symbol: symbol)
        let color = getStockColor(isPositive: quote.isPositive, isFlat: quote.isFlat)
        
        let isHero = totalCount == 1
        let isCompact = totalCount >= 5
        
        return VStack(alignment: .leading, spacing: isHero ? 3 : (isCompact ? 0 : 1)) {
            HStack(spacing: 2) {
                Text(symbol.name)
                    .font(.system(size: isHero ? 16 : (isCompact ? 10 : 12), weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .layoutPriority(1) // 绝对优先保证股票名称完整展示
                
                Spacer(minLength: 2)
                
                if !isCompact || totalCount <= 4 {
                    Text(symbol.code)
                        .font(.system(size: isHero ? 10 : 8, weight: .semibold, design: .monospaced))
                        .foregroundColor(Color(white: 0.6))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            
            Text(quote.price)
                .font(.system(size: isHero ? 28 : (isCompact ? 14 : 17), weight: .heavy, design: .rounded))
                .foregroundColor(color)
                .minimumScaleFactor(0.45)
                .lineLimit(1)
            
            HStack(spacing: 3) {
                Text(quote.priceChangePercent)
                    .font(.system(size: isHero ? 11 : (isCompact ? 8 : 9), weight: .heavy))
                    .foregroundColor(.white)
                    .padding(.horizontal, isCompact ? 2 : 3)
                    .padding(.vertical, 1)
                    .background(color)
                    .cornerRadius(3)
                
                Text(quote.priceChange)
                    .font(.system(size: isHero ? 10 : (isCompact ? 7 : 8), weight: .semibold))
                    .foregroundColor(color)
            }
        }
        .padding(isHero ? 8 : (isCompact ? 3 : 5))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(white: 0.12))
        .cornerRadius(6)
    }
    
    // MARK: - 画中画与 Mac 独立置顶悬浮窗控制按钮
    private var pipControlButton: some View {
        VStack(spacing: 8) {
            #if canImport(UIKit)
            Button(action: {
                if pipManager.isPiPActive {
                    pipManager.stopPiP()
                } else {
                    pipManager.startPiP()
                }
            }) {
                HStack(spacing: 10) {
                    Image(systemName: pipManager.isPiPActive ? "pip.exit" : "pip.enter")
                        .font(.system(size: 18, weight: .bold))
                    Text(pipManager.isPiPActive ? "关闭画中画" : "开启 16:9 极宽悬浮窗 (展示 \(min(pipStockCount, stockData.watchlist.count)) 只)")
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    LinearGradient(
                        colors: pipManager.isPiPActive ? [Color.red, Color.orange] : [Color.blue, Color.purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(14)
                .shadow(color: (pipManager.isPiPActive ? Color.red : Color.blue).opacity(0.3), radius: 8, x: 0, y: 4)
            }
            #endif
            
            #if canImport(AppKit)
            Button(action: {
                MacFloatingWindowManager.shared.toggleFloatingWindow()
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "macwindow.on.rectangle")
                        .font(.system(size: 15, weight: .bold))
                    Text(MacFloatingWindowManager.shared.isFloatingWindowOpen ? "关闭 Mac 跨桌面置顶悬浮窗" : "开启 Mac 跨桌面置顶悬浮窗 (Always on Top)")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(
                    LinearGradient(
                        colors: MacFloatingWindowManager.shared.isFloatingWindowOpen ? [Color.red, Color.orange] : [Color.blue, Color.indigo],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(12)
                .shadow(color: Color.blue.opacity(0.3), radius: 6, x: 0, y: 3)
            }
            #endif
        }
    }
    
    // MARK: - 自选股列表 (常态纯净无按钮，拖拽手势结束自动退出)
    private var watchlistSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("全部自选股 (\(stockData.watchlist.count)只)")
                    .font(.headline)
                
                Spacer()
                
                Button(action: {
                    inputStockCode = ""
                    addStockErrorMessage = nil
                    showingAddStockSheet = true
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("添加股票")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.blue)
                }
            }
            .padding(.horizontal, 4)
            
            VStack(spacing: 8) {
                ForEach(Array(stockData.watchlist.enumerated()), id: \.element.fullCode) { index, symbol in
                    let quote = stockData.quotes[symbol.fullCode] ?? StockQuote(symbol: symbol)
                    let isShownInPiP = index < pipStockCount
                    let color = getStockColor(isPositive: quote.isPositive, isFlat: quote.isFlat)
                    
                    SwipeableStockRow(
                        index: index,
                        symbol: symbol,
                        quote: quote,
                        isShownInPiP: isShownInPiP,
                        color: color,
                        isDragging: draggingStock == symbol,
                        activeSwipedId: $activeSwipedStockId,
                        onDelete: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                stockData.removeStock(symbol)
                            }
                        }
                    )
                    .onDrag {
                        self.draggingStock = symbol
                        #if os(iOS)
                        let impact = UIImpactFeedbackGenerator(style: .medium)
                        impact.impactOccurred()
                        #endif
                        return NSItemProvider(object: symbol.fullCode as NSString)
                    }
                    .onDrop(of: [.text], delegate: StockDropDelegate(
                        targetItem: symbol,
                        watchlist: $stockData.watchlist,
                        draggingItem: $draggingStock
                    ))
                }
            }
        }
    }
    
    // MARK: - 添加自选股弹窗
    private var addStockSheetView: some View {
        #if os(macOS)
        VStack(spacing: 16) {
            HStack {
                Text("添加自选股票")
                    .font(.headline)
                Spacer()
                Button("关闭") {
                    showingAddStockSheet = false
                }
                .keyboardShortcut(.cancelAction)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("输入 6 位股票或指数代码：")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    TextField("如 600519、300750、000001", text: $inputStockCode)
                        .font(.system(size: 15, weight: .medium))
                        .padding(10)
                        .background(Color.appSecondaryBackground)
                        .cornerRadius(8)
                    
                    if !inputStockCode.isEmpty {
                        Button(action: { inputStockCode = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            
            if let error = addStockErrorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }
            
            Button(action: {
                guard !inputStockCode.isEmpty else { return }
                isAddingStock = true
                addStockErrorMessage = nil
                
                stockData.addStock(input: inputStockCode) { result in
                    isAddingStock = false
                    switch result {
                    case .success:
                        showingAddStockSheet = false
                    case .failure(let error):
                        addStockErrorMessage = error.localizedDescription
                    }
                }
            }) {
                HStack {
                    if isAddingStock {
                        ProgressView()
                            .padding(.trailing, 6)
                    }
                    Text(isAddingStock ? "正在查询..." : "确认添加至自选")
                        .font(.headline)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(inputStockCode.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.blue)
                .cornerRadius(10)
            }
            .disabled(inputStockCode.trimmingCharacters(in: .whitespaces).isEmpty || isAddingStock)
            .buttonStyle(PlainButtonStyle())
            
            VStack(alignment: .leading, spacing: 8) {
                Text("💡 常用指数与热门股票代码示例：")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                let quickCodes = [
                    ("000001", "上证指数"),
                    ("399006", "创业板指"),
                    ("600519", "贵州茅台"),
                    ("300750", "宁德时代"),
                    ("688981", "中芯国际"),
                    ("002594", "比亚迪")
                ]
                
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(quickCodes, id: \.0) { item in
                        Button(action: {
                            inputStockCode = item.0
                        }) {
                            HStack {
                                Text(item.1)
                                    .font(.caption)
                                    .foregroundColor(.primary)
                                Spacer()
                                Text(item.0)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(8)
                            .background(Color.appSecondaryBackground)
                            .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            
            Spacer()
        }
        .padding(20)
        .frame(width: 440, height: 420)
        .background(Color.appBackground)
        #else
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("输入 6 位股票或指数代码：")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        TextField("如 600519、300750、000001", text: $inputStockCode)
                            .font(.system(size: 18, weight: .medium))
                            .keyboardType(.numbersAndPunctuation)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .padding(12)
                            .background(Color.appSecondaryBackground)
                            .cornerRadius(10)
                        
                        if !inputStockCode.isEmpty {
                            Button(action: { inputStockCode = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .padding(.top, 10)
                
                if let error = addStockErrorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                }
                
                Button(action: {
                    guard !inputStockCode.isEmpty else { return }
                    isAddingStock = true
                    addStockErrorMessage = nil
                    
                    stockData.addStock(input: inputStockCode) { result in
                        isAddingStock = false
                        switch result {
                        case .success:
                            showingAddStockSheet = false
                        case .failure(let error):
                            addStockErrorMessage = error.localizedDescription
                        }
                    }
                }) {
                    HStack {
                        if isAddingStock {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .padding(.trailing, 6)
                        }
                        Text(isAddingStock ? "正在查询..." : "确认添加至自选")
                            .font(.headline)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(inputStockCode.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.blue)
                    .cornerRadius(12)
                }
                .disabled(inputStockCode.trimmingCharacters(in: .whitespaces).isEmpty || isAddingStock)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("💡 常用指数与热门股票代码示例：")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    let quickCodes = [
                        ("000001", "上证指数"),
                        ("399006", "创业板指"),
                        ("600519", "贵州茅台"),
                        ("300750", "宁德时代"),
                        ("688981", "中芯国际"),
                        ("002594", "比亚迪")
                    ]
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(quickCodes, id: \.0) { item in
                            Button(action: {
                                inputStockCode = item.0
                            }) {
                                HStack {
                                    Text(item.1)
                                        .font(.caption)
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Text(item.0)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(8)
                                .background(Color.appSecondaryBackground)
                                .cornerRadius(8)
                            }
                        }
                    }
                }
                
                Spacer()
            }
            .padding(16)
            .background(Color.appBackground)
            .navigationTitle("添加自选股票")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("取消") {
                        showingAddStockSheet = false
                    }
                }
            }
        }
        #endif
    }
    
    // MARK: - 偏好设置
    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("行情与悬浮偏好")
                .font(.headline)
                .padding(.horizontal, 4)
            
            VStack(spacing: 0) {
                #if os(iOS)
                // iOS 专属：画中画股票数量 (1 ~ 8 只自适应铺满)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("展示股票数量: \(pipStockCount) 只")
                            .font(.body)
                        Text("支持 1 ~ 8 只，16:9 宽屏自动等比铺满全宽画布")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    
                    Stepper("", value: $pipStockCount, in: 1...8)
                        .labelsHidden()
                        .onChange(of: pipStockCount) { val in
                            #if canImport(UIKit)
                            pipManager.tickerViewController.setDisplayCount(val)
                            #endif
                        }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                // 快捷数量选择
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(1...8, id: \.self) { count in
                            Button(action: {
                                pipStockCount = count
                                #if canImport(UIKit)
                                pipManager.tickerViewController.setDisplayCount(count)
                                #endif
                            }) {
                                Text("\(count)只")
                                    .font(.system(size: 13, weight: pipStockCount == count ? .bold : .medium))
                                    .foregroundColor(pipStockCount == count ? .white : .primary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(pipStockCount == count ? Color.blue : Color.appTertiaryBackground)
                                    .cornerRadius(8)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
                
                Divider().padding(.leading, 16)
                
                Toggle(isOn: $autoPiP) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("回到桌面自动开启")
                            .font(.body)
                        Text("离开 App 时自动弹出 16:9 极宽行情画中画")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: autoPiP) { val in
                    pipManager.setAutoPiP(enabled: val)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                Divider().padding(.leading, 16)
                #endif
                
                Toggle(isOn: $isRedUpGreenDown) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("红涨绿跌配色")
                            .font(.body)
                        Text(isRedUpGreenDown ? "当前：红涨绿跌（A股大陆标准）" : "当前：绿涨红跌（国际习惯）")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: isRedUpGreenDown) { val in
                    #if canImport(UIKit)
                    pipManager.tickerViewController.isRedUpGreenDown = val
                    #endif
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                Divider().padding(.leading, 16)
                
                Toggle(isOn: $stockData.isMockMode) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("模拟行情波动模式")
                            .font(.body)
                        Text("在周末或非交易时段生成动态跳动行情用于演示")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: stockData.isMockMode) { val in
                    if val {
                        stockData.enableMockMode()
                    } else {
                        stockData.disableMockMode()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                #if os(macOS)
                Divider().padding(.leading, 16)
                
                // Mac 专属：悬浮窗贴边自动收起开关
                Toggle(isOn: $macWindowManager.autoHideEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Mac 悬浮窗靠边自动隐藏")
                            .font(.body)
                        Text("将小窗拖至屏幕边缘后自动向外收起，鼠标移入即刻滑出")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                if macWindowManager.autoHideEnabled {
                    Divider().padding(.leading, 16)
                    
                    // Mac 专属：收起延迟等待时间选择器 (默认 1.0 秒)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("靠边收起等待时间")
                                .font(.body)
                            Text("当前：\(macWindowManager.autoHideDelay == 0.5 ? "0.5" : "\(Int(macWindowManager.autoHideDelay))") 秒后自动收起")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        
                        HStack(spacing: 6) {
                            ForEach([0.5, 1.0, 2.0, 3.0, 5.0], id: \.self) { sec in
                                Button(action: {
                                    macWindowManager.autoHideDelay = sec
                                }) {
                                    Text(sec == 0.5 ? "0.5s" : "\(Int(sec))s")
                                        .font(.system(size: 12, weight: macWindowManager.autoHideDelay == sec ? .bold : .medium))
                                        .foregroundColor(macWindowManager.autoHideDelay == sec ? .white : .primary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5)
                                        .background(macWindowManager.autoHideDelay == sec ? Color.blue : Color.appTertiaryBackground)
                                        .cornerRadius(6)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                #endif
            }
            .background(Color.appSecondaryBackground)
            .cornerRadius(14)
        }
    }
    
    // MARK: - 使用说明
    private var instructionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            #if os(macOS)
            Text("💡 Mac 跨桌面置顶悬浮窗使用贴士")
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 5) {
                Text("1. 小窗支持跨桌面 Space 全局置顶（Always-on-Top），全屏工作时不中断。")
                Text("2. 悬浮窗最多展示 8 只自选行情，支持鼠标点按背景任意区域拖拽移动。")
                Text("3. 拖至屏幕左/右边缘 1 秒后自动向外收起，鼠标悬停边缘即可即刻展开。")
                Text("4. 鼠标悬停在右侧自选股条目上可直接点击红色垃圾桶图标快速删除。")
            }
            .font(.footnote)
            .foregroundColor(.secondary)
            .lineSpacing(3)
            #else
            Text("💡 16:9 极宽画中画使用贴士")
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 5) {
                Text("1. 全面采用 16:9 极宽屏比例，iOS 原生支持拉伸至接近手机屏幕 100% 宽度。")
                Text("2. 双指张开（Pinch to zoom）可直接将悬浮窗缩放至屏幕全宽且稳定驻留。")
                Text("3. 长按任意自选股票即可上下拖拽排序，松手自动落位并恢复常态。")
                Text("4. 向左滑动股票条目可滑出红色删除按钮，轻点空白处即可复位。")
            }
            .font(.footnote)
            .foregroundColor(.secondary)
            .lineSpacing(3)
            #endif
        }
        .padding(14)
        .background(Color.appTertiaryBackground)
        .cornerRadius(12)
    }
    
    // MARK: - 辅助计算
    private func getStockColor(isPositive: Bool, isFlat: Bool) -> Color {
        if isFlat {
            return Color.secondary
        }
        let red = Color(red: 0.92, green: 0.26, blue: 0.21)
        let green = Color(red: 0.18, green: 0.80, blue: 0.44)
        
        if isRedUpGreenDown {
            return isPositive ? red : green
        } else {
            return isPositive ? green : red
        }
    }
    
    private var marketDotColor: Color {
        if stockData.isMockMode {
            return .purple
        }
        if stockData.marketStatusText.contains("交易中") {
            return .green
        } else {
            return .orange
        }
    }
    
    private var formattedUpdateTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: stockData.lastUpdated) + " 更新"
    }
}

// MARK: - 长按拖拽排序 Drop 代理（拖动手势结束即自动关闭，无需点击空白处）
struct StockDropDelegate: DropDelegate {
    let targetItem: StockSymbol
    @Binding var watchlist: [StockSymbol]
    @Binding var draggingItem: StockSymbol?
    
    func dropEntered(info: DropInfo) {
        guard let dragging = draggingItem,
              dragging != targetItem,
              let from = watchlist.firstIndex(of: dragging),
              let to = watchlist.firstIndex(of: targetItem) else { return }
        
        if watchlist[to] != dragging {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                watchlist.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
            }
        }
    }
    
    func performDrop(info: DropInfo) -> Bool {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            draggingItem = nil
        }
        StockDataManager.shared.saveState()
        return true
    }
    
    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }
}

// MARK: - 常态纯净、手势触发才展示按钮的自选股单行组件
struct SwipeableStockRow: View {
    let index: Int
    let symbol: StockSymbol
    let quote: StockQuote
    let isShownInPiP: Bool
    let color: Color
    var isDragging: Bool = false
    @Binding var activeSwipedId: String?
    let onDelete: () -> Void
    
    @State private var dragOffset: CGFloat = 0
    @State private var isHovered: Bool = false
    
    private var isCurrentSwiped: Bool {
        activeSwipedId == symbol.fullCode
    }
    
    var body: some View {
        ZStack(alignment: .trailing) {
            // 背景删除按钮 (iOS: 仅在向左滑动手势发生后才展示)
            #if os(iOS)
            if dragOffset < -5 || isCurrentSwiped {
                HStack {
                    Spacer()
                    Button(role: .destructive, action: {
                        let generator = UINotificationFeedbackGenerator()
                        generator.notificationOccurred(.success)
                        onDelete()
                    }) {
                        VStack(spacing: 3) {
                            Image(systemName: "trash.fill")
                                .font(.system(size: 18, weight: .bold))
                            Text("删除")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(width: 74, height: 60)
                        .background(Color.red)
                        .cornerRadius(12)
                    }
                }
                .transition(.opacity)
            }
            #endif
            
            // 前景股票卡片
            stockCardContent
                .offset(x: isCurrentSwiped ? -78 : dragOffset)
                .scaleEffect(isDragging ? 1.03 : 1.0)
                .shadow(color: isDragging ? Color.black.opacity(0.2) : Color.clear, radius: 8, x: 0, y: 4)
                .opacity(isDragging ? 0.85 : 1.0)
                #if os(iOS)
                .gesture(
                    DragGesture(minimumDistance: 15, coordinateSpace: .local)
                        .onChanged { value in
                            if value.translation.width < 0 {
                                dragOffset = value.translation.width
                            } else if isCurrentSwiped {
                                dragOffset = -78 + value.translation.width
                            }
                        }
                        .onEnded { value in
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.76)) {
                                if value.translation.width < -120 {
                                    // 快速长滑直接删除
                                    let generator = UINotificationFeedbackGenerator()
                                    generator.notificationOccurred(.success)
                                    onDelete()
                                    activeSwipedId = nil
                                    dragOffset = 0
                                } else if value.translation.width < -40 {
                                    // 展开右侧删除按钮
                                    activeSwipedId = symbol.fullCode
                                    dragOffset = -78
                                } else {
                                    // 恢复原位
                                    activeSwipedId = nil
                                    dragOffset = 0
                                }
                            }
                        }
                )
                #endif
                #if os(macOS)
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.15)) {
                        self.isHovered = hovering
                    }
                }
                #endif
        }
    }
    
    private var stockCardContent: some View {
        HStack(spacing: 12) {
            // 拖拽把手图标：仅在按住并正在拖动时高亮提示，松手即隐藏
            if isDragging {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.secondary.opacity(0.8))
                    .padding(.leading, 2)
                    .transition(.scale.combined(with: .opacity))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(symbol.name)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    
                    if isShownInPiP {
                        Text("PiP 席位 \(index + 1)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.blue)
                            .cornerRadius(4)
                    }
                }
                
                HStack(spacing: 4) {
                    Text(symbol.code)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.secondary)
                    
                    Text(symbol.marketDisplayName)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Text(quote.price)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .frame(minWidth: 80, alignment: .trailing)
            
            Text(quote.priceChangePercent)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 76, height: 32)
                .background(color)
                .cornerRadius(6)
            
            #if os(macOS)
            // Mac 端鼠标悬停删除按钮
            if isHovered {
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.red)
                        .padding(6)
                        .background(Color.red.opacity(0.12))
                        .clipShape(Circle())
                }
                .buttonStyle(PlainButtonStyle())
                .transition(.opacity)
            }
            #endif
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(isShownInPiP ? Color.blue.opacity(0.06) : Color.appSecondaryBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isShownInPiP ? Color.blue.opacity(0.4) : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - 用于向 AVPictureInPictureController 提供载体 SourceView 的精确 16:9 锚点
#if canImport(UIKit)
final class PiPAnchorUIView: UIView {
    private var hasInitializedPiP = false
    
    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 50, bounds.height > 20 else { return }
        if !hasInitializedPiP || PiPManager.shared.pipController == nil {
            hasInitializedPiP = true
            PiPManager.shared.setupPiP(with: self)
        }
    }
}

struct PiPSourceAnchorView: UIViewRepresentable {
    func makeUIView(context: Context) -> PiPAnchorUIView {
        let view = PiPAnchorUIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        return view
    }
    
    func updateUIView(_ uiView: PiPAnchorUIView, context: Context) {}
}
#else
struct PiPSourceAnchorView: View {
    var body: some View {
        Color.clear
    }
}
#endif

