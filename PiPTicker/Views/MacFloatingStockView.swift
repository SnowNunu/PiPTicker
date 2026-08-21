import SwiftUI

/// Mac 跨桌面置顶独立悬浮看板视图 (像素级对标专业金融紧凑悬浮窗)
public struct MacFloatingStockView: View {
    @StateObject private var stockData = StockDataManager.shared
    @StateObject private var macWindowManager = MacFloatingWindowManager.shared
    
    var onClose: (() -> Void)? = nil
    
    @State private var isHovering: Bool = false
    @State private var showSettings: Bool = false
    @State private var selectedTab: String = "自选"
    @State private var isRedUpGreenDown: Bool = true
    
    public init(onClose: (() -> Void)? = nil) {
        self.onClose = onClose
    }
    
    public var body: some View {
        ZStack(alignment: .topTrailing) {
            // 1. 专业暗黑磨砂玻璃背景
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.08, green: 0.08, blue: 0.09).opacity(macWindowManager.windowOpacity))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            macWindowManager.isDocked ? Color.blue.opacity(0.8) : Color.white.opacity(0.10),
                            lineWidth: macWindowManager.isDocked ? 2 : 1
                        )
                )
            
            // 2. 主体金融看板垂直布局
            VStack(spacing: 0) {
                // 顶部窗口控制栏 (红黄绿小圆点 + 右侧设置/刷新/关闭)
                topWindowHeader
                
                // 顶部核心主行情与折线图卡片 (Hero Card)
                heroStockCard
                
                // 分类切换标签栏 (自选 ∨ / 沪深 ∨ / 指数)
                filterTabBar
                
                // 行情表头 (名称 / 最新价 / 今日涨幅)
                tableHeader
                
                // 紧凑股票行情列表 (支持平滑滚动与拖拽)
                stockListView
            }
            
            // 3. 悬浮窗收起时的边缘吸附提示把手
            if macWindowManager.isDocked {
                dockedEdgeHandle(edge: macWindowManager.dockedEdge)
            }
            
            // 4. 设置抽屉浮层
            if showSettings {
                macSettingsOverlay
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(macWindowManager.isDocked ? 0.8 : 0.6), radius: 12, x: 0, y: 6)
        #if os(macOS) || targetEnvironment(macCatalyst)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.16)) {
                self.isHovering = hovering
            }
            macWindowManager.setMouseHovering(hovering)
        }
        #endif
    }
    
    // MARK: - 1. 顶部控制栏 (红黄绿三色圆点 + 右侧快捷按钮)
    private var topWindowHeader: some View {
        HStack(spacing: 6) {
            // macOS 经典三色窗口微标
            HStack(spacing: 5) {
                Circle()
                    .fill(Color(red: 0.95, green: 0.36, blue: 0.34))
                    .frame(width: 9, height: 9)
                    .onTapGesture { onClose?() }
                Circle()
                    .fill(Color(red: 0.96, green: 0.74, blue: 0.22))
                    .frame(width: 9, height: 9)
                Circle()
                    .fill(Color(red: 0.30, green: 0.78, blue: 0.35))
                    .frame(width: 9, height: 9)
            }
            .padding(.leading, 2)
            
            Spacer()
            
            // 右侧工具图标群 (设置、刷新、关闭)
            HStack(spacing: 10) {
                Button(action: { showSettings.toggle() }) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(showSettings ? .blue : .white.opacity(0.65))
                }
                .buttonStyle(PlainButtonStyle())
                
                Button(action: { stockData.fetchQuotes() }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.65))
                        .rotationEffect(.degrees(stockData.isUpdating ? 360 : 0))
                        .animation(stockData.isUpdating ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: stockData.isUpdating)
                }
                .buttonStyle(PlainButtonStyle())
                
                Button(action: { onClose?() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.65))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
    
    // MARK: - 2. 顶部核心主行情与折线走势图 (Hero Card)
    private var heroStockCard: some View {
        let heroSymbol = stockData.watchlist.first ?? StockSymbol(code: "000001", market: "sh", name: "上证指数")
        let quote = stockData.quotes[heroSymbol.fullCode] ?? StockQuote(symbol: heroSymbol)
        let activeColor = getPriceColor(isPositive: quote.isPositive, isFlat: quote.isFlat)
        
        return HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                // 股票名称与市场代码
                HStack(spacing: 4) {
                    Text(heroSymbol.name)
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    
                    Text(heroSymbol.marketDisplayName)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))
                        .padding(.horizontal, 3)
                        .padding(.vertical, 1)
                        .background(Color.white.opacity(0.08))
                        .cornerRadius(3)
                }
                
                // 价格与涨跌幅
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(quote.price)
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundColor(activeColor)
                        .lineLimit(1)
                    
                    Text(quote.priceChangePercent)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(activeColor)
                }
            }
            
            Spacer()
            
            // 迷你走势折线图 (带高光与渐变阴影)
            MiniSparklineView(isPositive: quote.isPositive)
                .frame(width: 80, height: 32)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.03))
    }
    
    // MARK: - 3. 分类切换标签栏 (自选 ∨ / 沪深 ∨ / 指数)
    private var filterTabBar: some View {
        HStack(spacing: 14) {
            filterTabItem(title: "自选", hasDropdown: true, isSelected: selectedTab == "自选")
            filterTabItem(title: "沪深", hasDropdown: true, isSelected: selectedTab == "沪深")
            filterTabItem(title: "指数", hasDropdown: false, isSelected: selectedTab == "指数")
            
            Spacer()
            
            Text(formattedUpdateTime)
                .font(.system(size: 8.5, design: .monospaced))
                .foregroundColor(.white.opacity(0.35))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.02))
    }
    
    private func filterTabItem(title: String, hasDropdown: Bool, isSelected: Bool) -> some View {
        Button(action: { selectedTab = title }) {
            HStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? .white : .white.opacity(0.55))
                
                if hasDropdown {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 7, weight: .heavy))
                        .foregroundColor(isSelected ? .white.opacity(0.8) : .white.opacity(0.4))
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - 4. 行情表头 (名称 ⬍ / 最新价 ⬍ / 今日涨幅 ⬍)
    private var tableHeader: some View {
        HStack(spacing: 4) {
            HStack(spacing: 2) {
                Text("名称")
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 7))
            }
            .frame(minWidth: 90, alignment: .leading)
            
            Spacer()
            
            HStack(spacing: 2) {
                Text("最新价")
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 7))
            }
            .frame(width: 72, alignment: .trailing)
            
            HStack(spacing: 2) {
                Text("今日涨幅")
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 7))
            }
            .frame(width: 65, alignment: .trailing)
        }
        .font(.system(size: 9.5, weight: .medium))
        .foregroundColor(.white.opacity(0.40))
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.20))
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(Color.white.opacity(0.06)),
            alignment: .bottom
        )
    }
    
    // MARK: - 5. 紧凑股票行情列表 (最多展示 8 只自选股)
    private var stockListView: some View {
        let displayList = Array(stockData.watchlist.prefix(8))
        return ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(Array(displayList.enumerated()), id: \.element.fullCode) { index, symbol in
                    let quote = stockData.quotes[symbol.fullCode] ?? StockQuote(symbol: symbol)
                    stockRowItem(symbol: symbol, quote: quote, index: index)
                }
            }
        }
    }
    
    private func stockRowItem(symbol: StockSymbol, quote: StockQuote, index: Int) -> some View {
        let activeColor = getPriceColor(isPositive: quote.isPositive, isFlat: quote.isFlat)
        
        return HStack(spacing: 8) {
            // 左侧：股票彩色 Logo 微标 + 名称 + 市场代码
            HStack(spacing: 6) {
                // 股票 Logo 圆形徽标
                stockAvatarBadge(for: symbol, index: index)
                
                VStack(alignment: .leading, spacing: 1) {
                    Text(symbol.name)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    
                    Text("\(symbol.code) · \(symbol.marketDisplayName)")
                        .font(.system(size: 8.5, design: .monospaced))
                        .foregroundColor(.white.opacity(0.45))
                        .lineLimit(1)
                }
            }
            .frame(minWidth: 90, alignment: .leading)
            
            Spacer()
            
            // 中间：当前现价 + 现价等值/昨收
            VStack(alignment: .trailing, spacing: 1) {
                Text(quote.price)
                    .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                    .foregroundColor(activeColor)
                    .lineLimit(1)
                
                Text(quote.priceChange)
                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.40))
                    .lineLimit(1)
            }
            .frame(width: 72, alignment: .trailing)
            
            // 右侧：今日涨跌幅百分比微标
            Text(quote.priceChangePercent)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(activeColor)
                .frame(width: 65, alignment: .trailing)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(index % 2 == 0 ? Color.clear : Color.white.opacity(0.015))
        .contentShape(Rectangle())
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(Color.white.opacity(0.04)),
            alignment: .bottom
        )
    }
    
    /// 股票多彩质感圆形 Logo 徽标
    private func stockAvatarBadge(for symbol: StockSymbol, index: Int) -> some View {
        let colors: [Color] = [
            Color(red: 0.15, green: 0.40, blue: 0.85),
            Color(red: 0.55, green: 0.25, blue: 0.80),
            Color(red: 0.10, green: 0.65, blue: 0.60),
            Color(red: 0.85, green: 0.45, blue: 0.15),
            Color(red: 0.20, green: 0.50, blue: 0.70)
        ]
        let bg = colors[index % colors.count]
        let initial = String(symbol.name.prefix(1))
        
        return ZStack {
            Circle()
                .fill(bg)
                .frame(width: 22, height: 22)
            
            Text(initial)
                .font(.system(size: 10, weight: .black))
                .foregroundColor(.white)
        }
    }
    
    // MARK: - 靠边收起后的吸附把手
    @ViewBuilder
    private func dockedEdgeHandle(edge: DockEdge) -> some View {
        HStack {
            if edge == .left {
                Spacer()
                VStack(spacing: 4) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .black))
                        .foregroundColor(.blue)
                    Rectangle()
                        .fill(Color.blue)
                        .frame(width: 3, height: 28)
                        .cornerRadius(1.5)
                }
                .padding(.trailing, 2)
            } else {
                VStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9, weight: .black))
                        .foregroundColor(.blue)
                    Rectangle()
                        .fill(Color.blue)
                        .frame(width: 3, height: 28)
                        .cornerRadius(1.5)
                }
                .padding(.leading, 2)
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.blue.opacity(0.15))
        .allowsHitTesting(false)
    }
    
    // MARK: - 悬浮看板设置面板
    private var macSettingsOverlay: some View {
        VStack(spacing: 8) {
            HStack {
                Text("悬浮窗偏好设置")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Button(action: { showSettings = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.white.opacity(0.7))
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            Divider().background(Color.white.opacity(0.2))
            
            // 靠边自动收起开关与延迟时间配置
            Toggle(isOn: $macWindowManager.autoHideEnabled) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("靠边自动隐藏")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                    Text("小窗靠边后自动漂出，鼠标移入即时展开")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .toggleStyle(SwitchToggleStyle())
            
            if macWindowManager.autoHideEnabled {
                HStack {
                    Text("收起等待:")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.8))
                    Spacer()
                    ForEach([0.5, 1.0, 2.0, 3.0], id: \.self) { sec in
                        Button(action: { macWindowManager.autoHideDelay = sec }) {
                            Text(sec == 0.5 ? "0.5s" : "\(Int(sec))s")
                                .font(.system(size: 10, weight: macWindowManager.autoHideDelay == sec ? .bold : .medium))
                                .foregroundColor(macWindowManager.autoHideDelay == sec ? .white : .white.opacity(0.7))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(macWindowManager.autoHideDelay == sec ? Color.blue : Color.white.opacity(0.12))
                                .cornerRadius(4)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            
            // 透明度调节
            HStack {
                Text("透明度:")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.8))
                Slider(value: $macWindowManager.windowOpacity, in: 0.4...1.0)
                    .onChange(of: macWindowManager.windowOpacity) { val in
                        macWindowManager.updateOpacity(val)
                    }
            }
            
            // 配色切换
            Toggle(isOn: $isRedUpGreenDown) {
                Text("红涨绿跌配色")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.8))
            }
            .toggleStyle(SwitchToggleStyle())
        }
        .padding(10)
        .background(Color.black.opacity(0.94))
        .cornerRadius(10)
        .padding(6)
        .transition(.opacity)
    }
    
    private func getPriceColor(isPositive: Bool, isFlat: Bool) -> Color {
        if isFlat {
            return Color.white.opacity(0.65)
        }
        let red = Color(red: 0.95, green: 0.28, blue: 0.28)
        let green = Color(red: 0.22, green: 0.85, blue: 0.55)
        if isRedUpGreenDown {
            return isPositive ? red : green
        } else {
            return isPositive ? green : red
        }
    }
    
    private var formattedUpdateTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: stockData.lastUpdated)
    }
}

// MARK: - 迷你折线走势图组件 (Sparkline with Gradient Fill)
struct MiniSparklineView: View {
    let isPositive: Bool
    
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            
            // 模拟平滑趋势折线数据点
            let points: [CGPoint] = isPositive
                ? [CGPoint(x: 0, y: h * 0.80), CGPoint(x: w * 0.2, y: h * 0.65), CGPoint(x: w * 0.4, y: h * 0.70), CGPoint(x: w * 0.6, y: h * 0.45), CGPoint(x: w * 0.8, y: h * 0.35), CGPoint(x: w, y: h * 0.15)]
                : [CGPoint(x: 0, y: h * 0.20), CGPoint(x: w * 0.2, y: h * 0.35), CGPoint(x: w * 0.4, y: h * 0.30), CGPoint(x: w * 0.6, y: h * 0.55), CGPoint(x: w * 0.8, y: h * 0.65), CGPoint(x: w, y: h * 0.85)]
            
            ZStack {
                // 渐变填充阴影
                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: CGPoint(x: 0, y: h))
                    path.addLine(to: first)
                    for pt in points.dropFirst() {
                        path.addLine(to: pt)
                    }
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.35), Color.blue.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                
                // 折线本体
                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    for pt in points.dropFirst() {
                        path.addLine(to: pt)
                    }
                }
                .stroke(
                    Color(red: 0.35, green: 0.65, blue: 1.0),
                    style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }
}
