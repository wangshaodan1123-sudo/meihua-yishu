//
//  TimeDivinationView.swift
//  my  app
//
//  起卦主页面 — Tab 切换：时间起卦 / 数字起卦 / 硬币起卦
//

import SwiftUI

// MARK: - 配色

extension Color {
    static let bgBeige = Color(red: 0.96, green: 0.94, blue: 0.90)
    static let cardWhite = Color(red: 1.0, green: 0.99, blue: 0.97)
    static let accentBrown = Color(red: 0.45, green: 0.35, blue: 0.25)
    static let accentGold = Color(red: 0.78, green: 0.65, blue: 0.40)
    static let subtleGray = Color(red: 0.70, green: 0.67, blue: 0.63)
}

enum DivinationTab: String, CaseIterable {
    case time = "时间起卦"
    case number = "数字起卦"
    case coin = "硬币起卦"
    var icon: String {
        switch self {
        case .time: return "clock"
        case .number: return "number"
        case .coin: return "circle.circle"
        }
    }
}

// MARK: - 起卦主页

/// 每个 Tab 独立保存的状态
struct TabState {
    var result: HexagramResult?
    var showResult = false
    var divinationSource = ""
    var pendingResult: HexagramResult?
    var pendingSource = ""
    var isSaved = false
    var questionText = ""
    var aiLoading = false
    var aiError: String?
    var chatMessages: [ChatMessage] = []
    var chatHistory: [(role: String, content: String)] = []
    var followUpText = ""
    var showChat = false
}

struct DivinationMainView: View {
    @State private var selectedTab: DivinationTab = .time
    // 每个 tab 独立状态
    @State private var tabStates: [DivinationTab: TabState] = [
        .time: TabState(), .number: TabState(), .coin: TabState()
    ]
    @State private var showUnsavedAlert = false
    @State private var pendingNewResult: HexagramResult?
    @State private var pendingNewSource = ""
    @FocusState private var questionFocused: Bool
    @FocusState private var followUpFocused: Bool
    
    private var state: TabState {
        get { tabStates[selectedTab] ?? TabState() }
    }
    
    private func binding<T>(_ keyPath: WritableKeyPath<TabState, T>) -> Binding<T> {
        Binding(
            get: { tabStates[selectedTab]?[keyPath: keyPath] ?? TabState()[keyPath: keyPath] },
            set: { tabStates[selectedTab]?[keyPath: keyPath] = $0 }
        )
    }
    
    private var currentDivinationType: DivinationType {
        switch selectedTab {
        case .time: return .time
        case .number: return .number
        case .coin: return .coin
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            tabBar
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 20) {
                        switch selectedTab {
                        case .time:   TimeInputSection(onResult: handleResult)
                        case .number: NumberInputSection(onResult: handleResult)
                        case .coin:   CoinInputSection(onResult: handleResult)
                        }
                        if state.showResult, let result = state.result {
                            tripleHexagramView(result)
                                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        }
                        Spacer().frame(height: 20).id("bottom")
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                .scrollDismissesKeyboard(.interactively)
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        withAnimation(.easeOut(duration: 0.25)) {
                            proxy.scrollTo("bottom", anchor: .bottom)
                        }
                    }
                }
            }
        }
        .background(Color.bgBeige.ignoresSafeArea())
        .navigationTitle("每日一卦")
        .navigationBarTitleDisplayMode(.inline)
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .alert("是否保存当前卦象？", isPresented: $showUnsavedAlert) {
            Button("保存") {
                if let r = state.pendingResult {
                    let record = DivinationRecord(result: r, type: currentDivinationType, source: state.pendingSource, chatHistory: state.chatHistory)
                    DataStore.shared.saveRecord(record)
                    tabStates[selectedTab]?.isSaved = true
                }
                applyNewResult()
            }
            Button("不保存", role: .destructive) {
                applyNewResult()
            }
            Button("取消", role: .cancel) {
                pendingNewResult = nil
                pendingNewSource = ""
            }
        } message: {
            Text("当前卦象尚未保存，起新卦后将无法找回。")
        }
    }
    
    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(DivinationTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        selectedTab = tab  // 只切换 tab，不清空状态
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.icon).font(.system(size: 12))
                        Text(tab.rawValue).font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(selectedTab == tab ? .white : Color.accentBrown)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(selectedTab == tab ? Color.accentBrown : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(4)
        .background(Color.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 20).padding(.top, 8)
    }
    
    private func handleResult(r: HexagramResult, source: String) {
        // 如果当前 tab 有未保存的卦，先询问
        if state.showResult && !state.isSaved {
            pendingNewResult = r
            pendingNewSource = source
            showUnsavedAlert = true
        } else {
            pendingNewResult = r
            pendingNewSource = source
            applyNewResult()
        }
    }
    
    private func applyNewResult() {
        guard let r = pendingNewResult else { return }
        let source = pendingNewSource
        pendingNewResult = nil
        pendingNewSource = ""
        
        tabStates[selectedTab]?.result = r
        tabStates[selectedTab]?.showResult = true
        tabStates[selectedTab]?.divinationSource = source
        tabStates[selectedTab]?.pendingResult = r
        tabStates[selectedTab]?.pendingSource = source
        tabStates[selectedTab]?.isSaved = false
        tabStates[selectedTab]?.questionText = ""
        tabStates[selectedTab]?.aiError = nil
        tabStates[selectedTab]?.chatMessages = []
        tabStates[selectedTab]?.chatHistory = []
        tabStates[selectedTab]?.followUpText = ""
        tabStates[selectedTab]?.showChat = false
    }

    // MARK: - 三卦展示
    
    private func tripleHexagramView(_ result: HexagramResult) -> some View {
        let mutual = result.mutualHexagram
        let changed = result.changedHexagram
        let benLines = result.yaoTypes.map { $0.isYang ? 1 : 0 }
        let huLines = (mutual.lower.yaoLines + mutual.upper.yaoLines)
        let bianLines = result.yaoTypes.map { $0.changedIsYang ? 1 : 0 }
        
        return VStack(spacing: 16) {
            // 来源 + 保存图标
            HStack {
                Text(state.divinationSource)
                    .font(.system(size: 11)).foregroundStyle(Color.subtleGray)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Color.bgBeige).clipShape(Capsule())
                
                Spacer()
                
                Button {
                    if let r = state.pendingResult {
                        let record = DivinationRecord(result: r, type: currentDivinationType, source: state.pendingSource, chatHistory: state.chatHistory)
                        DataStore.shared.saveRecord(record)
                        withAnimation(.easeInOut(duration: 0.3)) {
                            tabStates[selectedTab]?.isSaved = true
                        }
                    }
                } label: {
                    Image(systemName: state.isSaved ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 18))
                        .foregroundStyle(state.isSaved ? Color.accentGold : Color.subtleGray)
                }
                .disabled(state.isSaved)
            }
            
            // 三卦并排
            HStack(alignment: .top, spacing: 10) {
                unifiedGuaCard(
                    title: "本卦", name: result.hexagramName,
                    upper: result.upperGua, lower: result.lowerGua,
                    lines: benLines, color: Color.accentBrown,
                    changingIndices: Set(result.yaoTypes.enumerated().filter { $0.element.isChanging }.map { $0.offset })
                )
                unifiedGuaCard(
                    title: "互卦", name: result.mutualHexagramName,
                    upper: mutual.upper, lower: mutual.lower,
                    lines: huLines, color: Color.accentBrown.opacity(0.7),
                    changingIndices: []
                )
                unifiedGuaCard(
                    title: "变卦", name: result.changedHexagramName,
                    upper: changed.upper, lower: changed.lower,
                    lines: bianLines, color: Color.accentGold,
                    changingIndices: []
                )
            }
            .padding(14)
            .background(Color.cardWhite)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            
            // 动爻信息
            let changingPositions = result.yaoTypes.enumerated()
                .filter { $0.element.isChanging }.map { $0.offset + 1 }
            if !changingPositions.isEmpty {
                HStack(spacing: 6) {
                    Circle().fill(Color.accentGold).frame(width: 6, height: 6)
                    Text("动爻：第 \(changingPositions.map { String($0) }.joined(separator: "、")) 爻")
                        .font(.system(size: 13)).foregroundStyle(Color.accentBrown)
                }
                .padding(.vertical, 8).padding(.horizontal, 16)
                .background(Color.cardWhite)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            
            // AI 解卦区域
            aiInterpretSection(result)
        }
    }
    
    // MARK: - AI 解卦
    
    private func aiInterpretSection(_ result: HexagramResult) -> some View {
        let mutual = result.mutualHexagram
        let changed = result.changedHexagram
        
        return VStack(spacing: 12) {
            // 首次提问输入
            if !state.showChat {
                HStack(spacing: 10) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "questionmark.bubble")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.accentGold)
                            .padding(.top, 2)
                        
                        TextField("想问的问题是什么？", text: binding(\.questionText), axis: .vertical)
                            .font(.system(size: 15))
                            .lineLimit(1...4)
                            .focused($questionFocused)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color.cardWhite)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.accentGold.opacity(0.5), lineWidth: 1.5)
                    )
                    .contentShape(Rectangle())
                    .onTapGesture { questionFocused = true }
                    
                    Button {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        Task { await performFirstAsk(result: result, mutual: mutual, changed: changed) }
                    } label: {
                        Group {
                            if state.aiLoading {
                                ProgressView().controlSize(.small).tint(.white)
                            } else {
                                Image(systemName: "sparkles").font(.system(size: 18))
                            }
                        }
                        .frame(width: 48, height: 48)
                        .background(
                            LinearGradient(colors: [Color.accentBrown, Color.accentGold],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                    }
                    .disabled(state.aiLoading)
                }
            }
            
            // 对话历史
            if state.showChat {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(state.chatHistory.enumerated()), id: \.offset) { index, msg in
                        if msg.role == "user" {
                            HStack {
                                Spacer()
                                Text(msg.content)
                                    .font(.system(size: 14)).foregroundStyle(.white)
                                    .padding(12)
                                    .background(Color.accentBrown)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 5) {
                                    Image(systemName: "sparkles").font(.system(size: 11)).foregroundStyle(Color.accentGold)
                                    Text("AI 解卦").font(.system(size: 12, weight: .medium)).foregroundStyle(Color.accentBrown)
                                }
                                Text(msg.content)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Color.accentBrown.opacity(0.85))
                                    .lineSpacing(4)
                            }
                            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.cardWhite)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    
                    if state.aiLoading {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.small).tint(Color.accentGold)
                            Text("思考中...").font(.system(size: 13)).foregroundStyle(Color.subtleGray)
                        }.padding(12)
                    }
                }
                
                // 追问输入
                HStack(spacing: 10) {
                    TextField("继续追问...", text: binding(\.followUpText), axis: .vertical)
                        .font(.system(size: 14))
                        .lineLimit(1...3)
                        .focused($followUpFocused)
                        .padding(12)
                        .background(Color.cardWhite)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Color.accentGold.opacity(0.4), lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture { followUpFocused = true }
                    
                    Button {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        Task { await performFollowUp() }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(state.followUpText.isEmpty || state.aiLoading ? Color.subtleGray : Color.accentBrown)
                    }
                    .disabled(state.followUpText.isEmpty || state.aiLoading)
                }
            }
            
            if let err = state.aiError {
                Text("❌ \(err)")
                    .font(.system(size: 12)).foregroundStyle(.red)
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.cardWhite)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }
    private let systemPrompt = "你是一位精通梅花易数的易学大师，擅长根据卦象为人解惑。请用通俗易懂的语言解卦，结合体用关系和五行生克进行分析。回答要有条理，语言温和。"
    
    @MainActor
    private func performFirstAsk(result: HexagramResult, mutual: (upper: BaGua, lower: BaGua), changed: (upper: BaGua, lower: BaGua)) async {
        let tab = selectedTab  // 捕获当前 tab
        tabStates[tab]?.aiLoading = true
        tabStates[tab]?.aiError = nil
        
        let question = (tabStates[tab]?.questionText ?? "").isEmpty ? "请综合分析此卦" : (tabStates[tab]?.questionText ?? "")
        let guaInfo = """
        我用梅花易数起卦，结果如下：
        本卦：\(result.hexagramName)（上卦\(result.upperGua.name)\(result.upperGua.nature)，下卦\(result.lowerGua.name)\(result.lowerGua.nature)）
        互卦：\(result.mutualHexagramName)（上卦\(mutual.upper.name)\(mutual.upper.nature)，下卦\(mutual.lower.name)\(mutual.lower.nature)）
        变卦：\(result.changedHexagramName)（上卦\(changed.upper.name)\(changed.upper.nature)，下卦\(changed.lower.name)\(changed.lower.nature)）
        动爻：第\(result.yaoTypes.enumerated().filter { $0.element.isChanging }.map { String($0.offset + 1) }.joined(separator: "、"))爻
        
        我要问的问题是：\(question)
        
        请根据梅花易数的体用关系、五行生克、卦象含义，为我详细解卦。
        """
        
        let initMessages: [ChatMessage] = [
            ChatMessage(role: .system, content: systemPrompt),
            ChatMessage(role: .user, content: guaInfo)
        ]
        tabStates[tab]?.chatMessages = initMessages
        tabStates[tab]?.chatHistory = [(role: "user", content: question)]
        
        do {
            let reply = try await AIServiceManager.shared.send(messages: initMessages)
            tabStates[tab]?.chatMessages.append(ChatMessage(role: .assistant, content: reply))
            tabStates[tab]?.chatHistory.append((role: "assistant", content: reply))
            tabStates[tab]?.showChat = true
        } catch {
            tabStates[tab]?.aiError = error.localizedDescription
        }
        
        tabStates[tab]?.aiLoading = false
    }
    
    @MainActor
    private func performFollowUp() async {
        let tab = selectedTab  // 捕获当前 tab
        let text = (tabStates[tab]?.followUpText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        tabStates[tab]?.aiLoading = true
        tabStates[tab]?.aiError = nil
        tabStates[tab]?.followUpText = ""
        tabStates[tab]?.chatMessages.append(ChatMessage(role: .user, content: text))
        tabStates[tab]?.chatHistory.append((role: "user", content: text))
        
        let messages = tabStates[tab]?.chatMessages ?? []
        do {
            let reply = try await AIServiceManager.shared.send(messages: messages)
            tabStates[tab]?.chatMessages.append(ChatMessage(role: .assistant, content: reply))
            tabStates[tab]?.chatHistory.append((role: "assistant", content: reply))
        } catch {
            tabStates[tab]?.aiError = error.localizedDescription
        }
        
        tabStates[tab]?.aiLoading = false
    }
    
    // MARK: - 统一卦象卡片（三卦大小一致）
    
    private let lineWidth: CGFloat = 48
    private let lineHeight: CGFloat = 5
    private let lineGap: CGFloat = 4
    private let segGap: CGFloat = 4
    
    private func unifiedGuaCard(title: String, name: String, upper: BaGua, lower: BaGua, lines: [Int], color: Color, changingIndices: Set<Int>) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Color.subtleGray)
            
            Text(name)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.55)
                .frame(height: 20)
            
            // 六爻图 — 固定尺寸
            VStack(spacing: lineGap) {
                ForEach((0..<6).reversed(), id: \.self) { i in
                    let isChanging = changingIndices.contains(i)
                    let c = isChanging ? Color.accentGold : color
                    unifiedYaoLine(isYang: lines[i] == 1, color: c)
                }
            }
            .frame(height: 6 * lineHeight + 5 * lineGap) // 固定高度
            
            // 上下卦
            Text("\(upper.symbol)\(upper.name)")
                .font(.system(size: 10))
                .foregroundStyle(Color.accentBrown.opacity(0.6))
            Text("\(lower.symbol)\(lower.name)")
                .font(.system(size: 10))
                .foregroundStyle(Color.accentBrown.opacity(0.6))
        }
        .padding(.vertical, 12).padding(.horizontal, 2)
        .frame(maxWidth: .infinity)
        .background(Color.bgBeige)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
    
    private func unifiedYaoLine(isYang: Bool, color: Color) -> some View {
        let segWidth = (lineWidth - segGap) / 2
        return HStack(spacing: segGap) {
            if isYang {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(color).frame(width: lineWidth, height: lineHeight)
            } else {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(color).frame(width: segWidth, height: lineHeight)
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(color).frame(width: segWidth, height: lineHeight)
            }
        }
        .frame(width: lineWidth, height: lineHeight)
    }
}

// MARK: - 六爻图组件（保留给其他地方可能用到）

struct HexagramLinesView: View {
    let yaoTypes: [YaoType]
    let changingYao: Int
    
    var body: some View {
        VStack(spacing: 5) {
            ForEach((0..<6).reversed(), id: \.self) { index in
                let yao = yaoTypes[index]
                let isChanging = yao.isChanging
                HStack(spacing: 6) {
                    Text("\(index + 1)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Color.subtleGray).frame(width: 14)
                    YaoLineView(isYang: yao.isYang, isChanging: isChanging, width: 100)
                    Text(isChanging ? (yao.isYang ? "○" : "✕") : " ")
                        .font(.system(size: 11)).foregroundStyle(Color.accentGold).frame(width: 14)
                }
            }
        }.padding(.vertical, 4)
    }
}

struct YaoLineView: View {
    let isYang: Bool
    let isChanging: Bool
    let width: CGFloat
    
    var body: some View {
        let color = isChanging ? Color.accentGold : Color.accentBrown
        let half = (width - 6) / 2
        HStack(spacing: 6) {
            if isYang {
                RoundedRectangle(cornerRadius: 3, style: .continuous).fill(color).frame(width: width, height: 7)
            } else {
                RoundedRectangle(cornerRadius: 3, style: .continuous).fill(color).frame(width: half, height: 7)
                RoundedRectangle(cornerRadius: 3, style: .continuous).fill(color).frame(width: half, height: 7)
            }
        }.frame(width: width)
    }
}

struct MiniHexagramLinesView: View {
    let upper: BaGua
    let lower: BaGua
    let color: Color
    
    var body: some View {
        let allLines = lower.yaoLines + upper.yaoLines
        VStack(spacing: 3) {
            ForEach((0..<6).reversed(), id: \.self) { index in
                HStack(spacing: 4) {
                    if allLines[index] == 1 {
                        RoundedRectangle(cornerRadius: 2, style: .continuous).fill(color).frame(width: 56, height: 5)
                    } else {
                        RoundedRectangle(cornerRadius: 2, style: .continuous).fill(color).frame(width: 24, height: 5)
                        RoundedRectangle(cornerRadius: 2, style: .continuous).fill(color).frame(width: 24, height: 5)
                    }
                }.frame(width: 56)
            }
        }
    }
}

// MARK: - 时间起卦输入

struct TimeInputSection: View {
    let onResult: (HexagramResult, String) -> Void
    @State private var selectedTime = Date()
    @State private var animating = false
    @State private var useCurrentTime = true
    
    var body: some View {
        VStack(spacing: 12) {
            // Tab 切换栏（放在卡片外面）
            HStack(spacing: 4) {
                tabButton(title: "当前时间起卦", icon: "clock.fill", selected: useCurrentTime) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        useCurrentTime = true
                        selectedTime = Date()
                    }
                }
                tabButton(title: "自选时间", icon: "calendar", selected: !useCurrentTime) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        useCurrentTime = false
                    }
                }
            }
            .padding(4)
            .background(Color.cardWhite)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            
            // 内容卡片
            VStack(spacing: 16) {
                if useCurrentTime {
                    currentTimeContent
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                } else {
                    customTimeContent
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .trailing).combined(with: .opacity)
                        ))
                }
                
                // 起卦按钮
                Button {
                    performDivination()
                } label: {
                    HStack(spacing: 5) {
                        if animating { ProgressView().controlSize(.small).tint(.white) }
                        Text(animating ? "起卦中..." : "起卦")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Color.accentBrown)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(animating)
            }
            .padding(20)
            .background(Color.cardWhite)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }
    
    // MARK: - 当前时间内容
    
    private var currentTimeContent: some View {
        VStack(spacing: 8) {
            let cal = Calendar.current
            let h = cal.component(.hour, from: selectedTime)
            let m = cal.component(.minute, from: selectedTime)
            
            Image(systemName: "clock.fill")
                .font(.system(size: 28))
                .foregroundStyle(Color.accentGold.opacity(0.6))
            
            Text(String(format: "%02d:%02d", h, m))
                .font(.system(size: 36, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.accentBrown)
            
            Text("将以当前时间起卦")
                .font(.system(size: 12))
                .foregroundStyle(Color.subtleGray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
    
    // MARK: - 自选时间内容
    
    private var customTimeContent: some View {
        VStack(spacing: 8) {
            DatePicker("起卦时间", selection: $selectedTime, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            
            let cal = Calendar.current
            let h = cal.component(.hour, from: selectedTime)
            let m = cal.component(.minute, from: selectedTime)
            Text("已选时间：\(String(format: "%02d:%02d", h, m))")
                .font(.system(size: 13)).foregroundStyle(Color.subtleGray)
        }
    }
    
    // MARK: - Tab 按钮
    
    private func tabButton(title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 12))
                Text(title).font(.system(size: 13, weight: .medium))
            }
            .foregroundStyle(selected ? .white : Color.accentBrown)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(selected ? Color.accentBrown : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
    
    private func performDivination() {
        animating = true
        if useCurrentTime { selectedTime = Date() }
        let cal = Calendar.current
        let h = cal.component(.hour, from: selectedTime)
        let m = cal.component(.minute, from: selectedTime)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let r = TimeDivination.divineByTime(hour: h, minute: m)
            onResult(r, "时间起卦：\(String(format: "%02d:%02d", h, m))")
            animating = false
        }
    }
}

// MARK: - 数字起卦输入

struct NumberInputSection: View {
    let onResult: (HexagramResult, String) -> Void
    @State private var inputDigits = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("数字起卦").font(.system(size: 15, weight: .medium)).foregroundStyle(Color.accentBrown)
                Spacer()
                Text("输入4位数字").font(.system(size: 12)).foregroundStyle(Color.subtleGray)
            }
            HStack(spacing: 12) {
                TextField("例如 1234", text: $inputDigits)
                    .keyboardType(.numberPad)
                    .font(.system(size: 28, weight: .medium, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .focused($isFocused)
                    .onChange(of: inputDigits) { v in
                        let f = v.filter { $0.isNumber }
                        if f.count > 4 { inputDigits = String(f.prefix(4)) }
                        else if f != v { inputDigits = f }
                    }
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .background(Color.bgBeige)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .contentShape(Rectangle())
                    .onTapGesture { isFocused = true }
                
                Button {
                    isFocused = false
                    guard let r = TimeDivination.divineByNumbers(inputDigits) else { return }
                    onResult(r, "数字起卦：\(inputDigits)")
                } label: {
                    Text("起卦").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 24).padding(.vertical, 14)
                        .background(inputDigits.count == 4 ? Color.accentBrown : Color.subtleGray)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .disabled(inputDigits.count != 4)
            }
        }
        .padding(20).background(Color.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: - 硬币起卦

/// 硬币结果
enum CoinResult: String, CaseIterable {
    case allFlower = "全花"      // 老阴 6 → 阴（动爻，变阳）
    case oneFlower = "一花两字"   // 少阳 7 → 阳（不变）
    case twoFlower = "两花一字"   // 少阴 8 → 阴（不变）
    case allWord   = "全字"      // 老阳 9 → 阳（动爻，变阴）
    
    var yaoType: YaoType {
        switch self {
        case .allFlower: return .laoYin    // 动爻
        case .oneFlower: return .shaoYang
        case .twoFlower: return .shaoYin
        case .allWord:   return .laoYang   // 动爻
        }
    }
    
    var coinDisplay: String {
        switch self {
        case .allFlower: return "🌸🌸🌸"
        case .oneFlower: return "🌸📝📝"
        case .twoFlower: return "🌸🌸📝"
        case .allWord:   return "📝📝📝"
        }
    }
}

struct CoinInputSection: View {
    let onResult: (HexagramResult, String) -> Void
    @State private var coinResults: [CoinResult?] = Array(repeating: nil, count: 6)
    @State private var currentYao = 0
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("硬币起卦").font(.system(size: 15, weight: .medium)).foregroundStyle(Color.accentBrown)
                Spacer()
                Text("从初爻到六爻").font(.system(size: 12)).foregroundStyle(Color.subtleGray)
            }
            
            // 六爻状态列表（从下到上：第6爻在顶，第1爻在底）
            VStack(spacing: 6) {
                ForEach((0..<6).reversed(), id: \.self) { index in
                    let isCurrent = index == currentYao && currentYao < 6
                    HStack(spacing: 10) {
                        Text("第\(index + 1)爻")
                            .font(.system(size: 13, weight: isCurrent ? .semibold : .regular))
                            .foregroundStyle(isCurrent ? Color.accentBrown : Color.subtleGray)
                            .frame(width: 48, alignment: .leading)
                        
                        if let coin = coinResults[index] {
                            Text(coin.coinDisplay).font(.system(size: 14))
                            Text(coin.rawValue).font(.system(size: 11))
                                .foregroundStyle(Color.accentBrown.opacity(0.7))
                            Text(coin.yaoType.isYang ? "—" : "- -")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundStyle(coin.yaoType.isChanging ? Color.accentGold : Color.accentBrown)
                            if coin.yaoType.isChanging {
                                Text("动").font(.system(size: 9)).foregroundStyle(.white)
                                    .padding(.horizontal, 5).padding(.vertical, 2)
                                    .background(Color.accentGold).clipShape(Capsule())
                            }
                            Spacer()
                        } else if isCurrent {
                            Text("← 请选择").font(.system(size: 12)).foregroundStyle(Color.accentGold)
                            Spacer()
                        } else {
                            Text("等待中").font(.system(size: 12)).foregroundStyle(Color.subtleGray.opacity(0.4))
                            Spacer()
                        }
                    }
                    .padding(.vertical, 7).padding(.horizontal, 12)
                    .background(isCurrent ? Color.accentGold.opacity(0.08) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            
            // 选择按钮
            if currentYao < 6 {
                VStack(spacing: 8) {
                    Text("第 \(currentYao + 1) 爻 — 选择结果")
                        .font(.system(size: 12)).foregroundStyle(Color.subtleGray)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(CoinResult.allCases, id: \.self) { coin in
                            Button { selectCoin(coin) } label: {
                                VStack(spacing: 4) {
                                    Text(coin.coinDisplay).font(.system(size: 16))
                                    Text(coin.rawValue).font(.system(size: 12, weight: .medium))
                                }
                                .foregroundStyle(Color.accentBrown)
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(Color.bgBeige)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                    }
                }
            }

            // 重置 & 起卦
            HStack(spacing: 12) {
                Button { resetCoins() } label: {
                    Text("重置").font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.subtleGray)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Color.bgBeige)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                
                let allDone = coinResults.allSatisfy { $0 != nil }
                Button { buildCoinResult() } label: {
                    Text("起卦").font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(allDone ? Color.accentBrown : Color.subtleGray)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(!allDone)
            }
        }
        .padding(20).background(Color.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
    
    private func selectCoin(_ coin: CoinResult) {
        guard currentYao < 6 else { return }
        coinResults[currentYao] = coin
        currentYao += 1
    }
    
    private func resetCoins() {
        coinResults = Array(repeating: nil, count: 6)
        currentYao = 0
    }
    
    private func buildCoinResult() {
        let yaoTypes = coinResults.compactMap { $0?.yaoType }
        guard yaoTypes.count == 6 else { return }
        
        let lowerLines = yaoTypes[0...2].map { $0.isYang ? 1 : 0 }
        let upperLines = yaoTypes[3...5].map { $0.isYang ? 1 : 0 }
        
        let lowerGua = BaGua.fromLines(Array(lowerLines))
        let upperGua = BaGua.fromLines(Array(upperLines))
        
        // 动爻取第一个变爻位置（用于显示），实际变卦会翻转所有动爻
        let changingYao = (yaoTypes.firstIndex(where: { $0.isChanging }) ?? 5) + 1
        
        let result = HexagramResult(
            upperGua: upperGua, lowerGua: lowerGua,
            changingYao: changingYao, yaoTypes: yaoTypes
        )
        onResult(result, "硬币起卦")
    }
}

#Preview {
    NavigationStack {
        DivinationMainView()
    }
}
