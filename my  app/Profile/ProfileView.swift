//
//  ProfileView.swift
//  my  app
//
//  我的页面
//

import SwiftUI
import PhotosUI

struct ProfileView: View {
    @ObservedObject var store = DataStore.shared
    @State private var showEditProfile = false
    @State private var filterType: DivinationType? = nil
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                profileCard
                filterBar
                historyList
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .background(Color.bgBeige.ignoresSafeArea())
        .navigationTitle("我的")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEditProfile) {
            EditProfileView(store: store)
        }
    }
    
    // MARK: - 头像昵称卡片
    
    private var profileCard: some View {
        HStack(spacing: 16) {
            // 头像
            if let data = store.profile.avatarData,
               let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable().scaledToFill()
                    .frame(width: 60, height: 60)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.accentGold.opacity(0.3))
                    .frame(width: 60, height: 60)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(Color.accentBrown.opacity(0.5))
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(store.profile.nickname)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.accentBrown)
                Text("共 \(store.records.count) 条卦象记录")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.subtleGray)
            }
            
            Spacer()
            
            Button {
                showEditProfile = true
            } label: {
                Image(systemName: "pencil.circle")
                    .font(.system(size: 22))
                    .foregroundStyle(Color.accentGold)
            }
        }
        .padding(20)
        .background(Color.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - 筛选栏
    
    private var filterBar: some View {
        HStack(spacing: 6) {
            filterButton(title: "全部", type: nil)
            ForEach(DivinationType.allCases, id: \.self) { type in
                filterButton(title: type.rawValue, type: type)
            }
        }
        .padding(4)
        .background(Color.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    
    private func filterButton(title: String, type: DivinationType?) -> some View {
        let isSelected = filterType == type
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { filterType = type }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(isSelected ? .white : Color.accentBrown)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(isSelected ? Color.accentBrown : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
    
    // MARK: - 历史记录列表
    
    private var historyList: some View {
        let filtered = store.filterRecords(by: filterType)
        return VStack(spacing: 12) {
            if filtered.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.system(size: 32))
                        .foregroundStyle(Color.subtleGray.opacity(0.5))
                    Text("暂无记录")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.subtleGray)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(filtered) { record in
                    SwipeToDeleteWrapper(onDelete: { DataStore.shared.deleteRecord(record) }) {
                        NavigationLink(destination: RecordDetailView(record: record)) {
                            recordCard(record)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
    }
    
    // MARK: - 单条记录卡片（三卦并排）
    
    private func recordCard(_ record: DivinationRecord) -> some View {
        VStack(spacing: 12) {
            // 顶部信息
            HStack {
                Text(record.type.rawValue)
                    .font(.system(size: 11))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color.accentGold)
                    .clipShape(Capsule())
                Text(record.source)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.subtleGray)
                Spacer()
                Text(record.dateFormatted)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.subtleGray)
            }
            
            // 三卦并排
            HStack(spacing: 8) {
                compactGuaCard(
                    title: "本卦", name: record.hexagramName,
                    upper: record.upperGua, lower: record.lowerGua,
                    color: Color.accentBrown
                )
                compactGuaCard(
                    title: "互卦", name: record.mutualName,
                    upper: record.mutualUpper, lower: record.mutualLower,
                    color: Color.accentBrown.opacity(0.7)
                )
                compactGuaCard(
                    title: "变卦", name: record.changedName,
                    upper: record.changedUpper, lower: record.changedLower,
                    color: Color.accentGold
                )
            }
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .background(Color.cardWhite)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contextMenu {
            Button(role: .destructive) {
                DataStore.shared.deleteRecord(record)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    // MARK: - 紧凑卦象卡片
    
    private func compactGuaCard(title: String, name: String, upper: BaGua, lower: BaGua, color: Color) -> some View {
        VStack(alignment: .center, spacing: 6) {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(Color.subtleGray)
            Text(name)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .lineLimit(1).minimumScaleFactor(0.6)
            
            // 迷你六爻
            let allLines = lower.yaoLines + upper.yaoLines
            let lineW: CGFloat = 36
            let lineGap: CGFloat = 3
            let halfW: CGFloat = (lineW - lineGap) / 2
            VStack(spacing: 2) {
                ForEach((0..<6).reversed(), id: \.self) { i in
                    HStack(spacing: lineGap) {
                        if allLines[i] == 1 {
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(color).frame(width: lineW, height: 3.5)
                        } else {
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(color).frame(width: halfW, height: 3.5)
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(color).frame(width: halfW, height: 3.5)
                        }
                    }.frame(width: lineW)
                }
            }
            
            Text("\(upper.symbol)\(lower.symbol)")
                .font(.system(size: 11))
                .foregroundStyle(Color.subtleGray)
        }
        .padding(.vertical, 10).padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .background(Color.bgBeige)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

// MARK: - 编辑资料页

struct EditProfileView: View {
    @ObservedObject var store: DataStore
    @Environment(\.dismiss) var dismiss
    @State private var nickname: String = ""
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var avatarData: Data? = nil
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // 头像选择
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    if let data = avatarData, let img = UIImage(data: data) {
                        Image(uiImage: img)
                            .resizable().scaledToFill()
                            .frame(width: 90, height: 90)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.accentGold, lineWidth: 2))
                    } else {
                        Circle()
                            .fill(Color.accentGold.opacity(0.2))
                            .frame(width: 90, height: 90)
                            .overlay(
                                VStack(spacing: 4) {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 24))
                                    Text("选择头像")
                                        .font(.system(size: 10))
                                }
                                .foregroundStyle(Color.accentBrown.opacity(0.6))
                            )
                    }
                }
                .onChange(of: selectedPhoto) { newItem in
                    Task {
                        if let data = try? await newItem?.loadTransferable(type: Data.self) {
                            avatarData = data
                        }
                    }
                }
                
                // 昵称输入
                VStack(alignment: .leading, spacing: 8) {
                    Text("昵称").font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.accentBrown)
                    TextField("输入昵称", text: $nickname)
                        .font(.system(size: 16))
                        .padding(12)
                        .background(Color.bgBeige)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding(.top, 32)
            .background(Color.cardWhite.ignoresSafeArea())
            .navigationTitle("编辑资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(Color.subtleGray)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        var p = store.profile
                        p.nickname = nickname.isEmpty ? "易学爱好者" : nickname
                        p.avatarData = avatarData
                        store.updateProfile(p)
                        dismiss()
                    }
                    .foregroundStyle(Color.accentBrown)
                }
            }
            .onAppear {
                nickname = store.profile.nickname
                avatarData = store.profile.avatarData
            }
        }
    }
}

// MARK: - 左滑删除包装器

struct SwipeToDeleteWrapper<Content: View>: View {
    let onDelete: () -> Void
    let content: () -> Content
    
    @State private var offset: CGFloat = 0
    @State private var showDelete = false
    
    private let deleteWidth: CGFloat = 80
    
    init(onDelete: @escaping () -> Void, @ViewBuilder content: @escaping () -> Content) {
        self.onDelete = onDelete
        self.content = content
    }
    
    var body: some View {
        ZStack(alignment: .trailing) {
            // 删除按钮（底层）
            Button {
                withAnimation(.easeOut(duration: 0.25)) {
                    onDelete()
                    offset = 0
                    showDelete = false
                }
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 16))
                    Text("删除")
                        .font(.system(size: 11))
                }
                .foregroundStyle(.white)
                .frame(width: deleteWidth)
                .frame(maxHeight: .infinity)
                .background(Color.red)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .opacity(showDelete ? 1 : 0)
            
            // 内容（上层，可滑动）
            content()
                .offset(x: offset)
                .gesture(
                    DragGesture(minimumDistance: 20)
                        .onChanged { value in
                            let translation = value.translation.width
                            if translation < 0 {
                                offset = max(translation, -deleteWidth - 10)
                            } else if showDelete {
                                offset = min(-deleteWidth + translation, 0)
                            }
                        }
                        .onEnded { value in
                            withAnimation(.easeOut(duration: 0.2)) {
                                if value.translation.width < -40 {
                                    offset = -deleteWidth
                                    showDelete = true
                                } else {
                                    offset = 0
                                    showDelete = false
                                }
                            }
                        }
                )
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        ProfileView()
    }
}
