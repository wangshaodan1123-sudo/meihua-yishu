//
//  DataStore.swift
//  my  app
//
//  本地数据持久化
//

import Foundation
import Combine

class DataStore: ObservableObject {
    static let shared = DataStore()
    
    @Published var records: [DivinationRecord] = []
    @Published var profile: UserProfile = .defaultProfile
    
    private let recordsKey = "divination_records"
    private let profileKey = "user_profile"
    
    init() {
        loadRecords()
        loadProfile()
    }
    
    // MARK: - 记录
    
    func saveRecord(_ record: DivinationRecord) {
        records.insert(record, at: 0)
        persistRecords()
    }
    
    func updateRecord(_ record: DivinationRecord) {
        if let idx = records.firstIndex(where: { $0.id == record.id }) {
            records[idx] = record
            persistRecords()
        }
    }
    
    func deleteRecord(_ record: DivinationRecord) {
        records.removeAll { $0.id == record.id }
        persistRecords()
    }
    
    func filterRecords(by type: DivinationType?) -> [DivinationRecord] {
        guard let type = type else { return records }
        return records.filter { $0.type == type }
    }
    
    private func persistRecords() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: recordsKey)
        }
    }
    
    private func loadRecords() {
        guard let data = UserDefaults.standard.data(forKey: recordsKey),
              let saved = try? JSONDecoder().decode([DivinationRecord].self, from: data)
        else { return }
        records = saved
    }
    
    // MARK: - 用户资料
    
    func updateProfile(_ profile: UserProfile) {
        self.profile = profile
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: profileKey)
        }
    }
    
    private func loadProfile() {
        guard let data = UserDefaults.standard.data(forKey: profileKey),
              let saved = try? JSONDecoder().decode(UserProfile.self, from: data)
        else { return }
        profile = saved
    }
}
