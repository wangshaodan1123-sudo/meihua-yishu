//
//  RecordDetailView.swift
//  my  app
//
//  卦象详情页 — 展示三卦 + AI 对话历史 + 追问
//

import SwiftUI

struct RecordDetailView: View {
    @State var record: DivinationRecord
    @ObservedObject var store = DataStore.shared
    @State private var followUpText = ""
    @State private var aiLoading = false
    @State private var aiError: String?
    @State private var chatMessages: [ChatMessage] = [] // 运行时对话上下文
    
    private let systemPrompt = "你是一位精通梅花易数的易学大师，擅长根据卦象为人解惑。请用通俗易懂的语言解卦，结合体用关系和五行生克进行分析。回答要有条理，语言温和。"
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    infoHeader
                    tripleGuaSection
                    changingYaoSection
                    chatSection
                    Spacer().frame(height: 10).id("detailBottom")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation { proxy.scrollTo("detailBottom", anchor: .bottom) }
                }
            }
        }
        .background(Color.bgBeige.ignoresSafeArea())
        .navigationTitle(record.hexagramName)
        .navigationBarTitleDisplayMode(.inline)
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .onAppear { rebuildChatContext() }
    }
    
    /// 从历史记录重建 AI 对话上下文
    private func rebuildChatContext() {
        chatMessages = [ChatMessage(role: .system, content: systemPrompt)]
        for msg in record.chatHistory {
            let role: MessageRole = msg.role == "user" ? .user : .assistant
            chatMessages.append(ChatMessage(role: role, content: msg.content))
        }
    }

    // MARK: - 顶部信息
    
    private var infoHeader: some View {
        HStack {
            Text(record.type.rawValue)
                .font(.system(size: 11)).foregroundStyle(.white)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(Color.accentGold).clipShape(Capsule())
            Text(record.source)
                .font(.system(size: 12)).foregroundStyle(Color.subtleGray)
            Spacer()
            Text(record.dateFormatted)
                .font(.system(size: 11)).foregroundStyle(Color.subtleGray)
        }
        .padding(16)
        .background(Color.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
    
    // MARK: - 三卦并排
    
    private let lw: CGFloat = 48, lh: CGFloat = 5, lg: CGFloat = 4, sg: CGFloat = 4
    
    private var tripleGuaSection: some View {
        HStack(alignment: .top, spacing: 10) {
            guaCard(title: "本卦", name: record.hexagramName, upper: record.upperGua, lower: record.lowerGua, color: .accentBrown)
            guaCard(title: "互卦", name: record.mutualName, upper: record.mutualUpper, lower: record.mutualLower, color: Color.accentBrown.opacity(0.7))
            guaCard(title: "变卦", name: record.changedName, upper: record.changedUpper, lower: record.changedLower, color: .accentGold)
        }
        .padding(14).background(Color.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
    
    private func guaCard(title: String, name: String, upper: BaGua, lower: BaGua, color: Color) -> some View {
        let lines = lower.yaoLines + upper.yaoLines
        return VStack(spacing: 8) {
            Text(title).font(.system(size: 11)).foregroundStyle(Color.subtleGray)
            Text(name).font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.55).frame(height: 20)
            VStack(spacing: lg) {
                ForEach((0..<6).reversed(), id: \.self) { i in
                    let half = (lw - sg) / 2
                    HStack(spacing: sg) {
                        if lines[i] == 1 {
                            RoundedRectangle(cornerRadius: 2, style: .continuous).fill(color).frame(width: lw, height: lh)
                        } else {
                            RoundedRectangle(cornerRadius: 2, style: .continuous).fill(color).frame(width: half, height: lh)
                            RoundedRectangle(cornerRadius: 2, style: .continuous).fill(color).frame(width: half, height: lh)
                        }
                    }.frame(width: lw, height: lh)
                }
            }.frame(height: 6 * lh + 5 * lg)
            Text("\(upper.symbol)\(upper.name)").font(.system(size: 10)).foregroundStyle(Color.accentBrown.opacity(0.6))
            Text("\(lower.symbol)\(lower.name)").font(.system(size: 10)).foregroundStyle(Color.accentBrown.opacity(0.6))
        }
        .padding(.vertical, 12).padding(.horizontal, 2).frame(maxWidth: .infinity)
        .background(Color.bgBeige).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
    
    // MARK: - 动爻
    
    private var changingYaoSection: some View {
        let yaoTypes = record.yaoTypeRaws.compactMap { raw -> YaoType? in
            switch raw { case 0: return .laoYin; case 1: return .shaoYang; case 2: return .shaoYin; case 3: return .laoYang; default: return nil }
        }
        let positions = yaoTypes.enumerated().filter { $0.element.isChanging }.map { $0.offset + 1 }
        return Group {
            if !positions.isEmpty {
                HStack(spacing: 6) {
                    Circle().fill(Color.accentGold).frame(width: 6, height: 6)
                    Text("动爻：第 \(positions.map { String($0) }.joined(separator: "、")) 爻")
                        .font(.system(size: 13)).foregroundStyle(Color.accentBrown)
                }
                .padding(.vertical, 8).padding(.horizontal, 16)
                .background(Color.cardWhite)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    // MARK: - AI 对话 + 追问
    
    private var chatSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 5) {
                Image(systemName: "sparkles").font(.system(size: 13)).foregroundStyle(Color.accentGold)
                Text("AI 解卦").font(.system(size: 14, weight: .medium)).foregroundStyle(Color.accentBrown)
            }
            
            if record.chatHistory.isEmpty {
                Text("暂无 AI 解卦记录")
                    .font(.system(size: 13)).foregroundStyle(Color.subtleGray)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(record.chatHistory.enumerated()), id: \.offset) { _, msg in
                    if msg.role == "user" {
                        HStack {
                            Spacer()
                            Text(msg.content)
                                .font(.system(size: 14)).foregroundStyle(.white)
                                .padding(12).background(Color.accentBrown)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    } else {
                        Text(msg.content)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.accentBrown.opacity(0.85))
                            .lineSpacing(4).padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.cardWhite)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
            
            // 加载中
            if aiLoading {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small).tint(Color.accentGold)
                    Text("思考中...").font(.system(size: 13)).foregroundStyle(Color.subtleGray)
                }.padding(8)
            }
            
            // 错误
            if let err = aiError {
                Text("❌ \(err)")
                    .font(.system(size: 12)).foregroundStyle(.red)
                    .padding(8)
            }
            
            // 追问输入
            HStack(spacing: 10) {
                TextField("继续追问...", text: $followUpText, axis: .vertical)
                    .font(.system(size: 14))
                    .lineLimit(1...3)
                    .padding(12)
                    .background(Color.cardWhite)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.accentGold.opacity(0.4), lineWidth: 1)
                    )
                
                Button {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    Task { await sendFollowUp() }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(followUpText.isEmpty || aiLoading ? Color.subtleGray : Color.accentBrown)
                }
                .disabled(followUpText.isEmpty || aiLoading)
            }
        }
        .padding(16)
        .background(Color.cardWhite.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
    
    @MainActor
    private func sendFollowUp() async {
        let text = followUpText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        aiLoading = true
        aiError = nil
        followUpText = ""
        
        // 加到运行时上下文
        chatMessages.append(ChatMessage(role: .user, content: text))
        // 加到记录
        record.chatHistory.append(AIChatRecord(role: "user", content: text))
        
        do {
            let reply = try await AIServiceManager.shared.send(messages: chatMessages)
            chatMessages.append(ChatMessage(role: .assistant, content: reply))
            record.chatHistory.append(AIChatRecord(role: "assistant", content: reply))
            // 持久化更新
            store.updateRecord(record)
        } catch {
            aiError = error.localizedDescription
        }
        
        aiLoading = false
    }
}
