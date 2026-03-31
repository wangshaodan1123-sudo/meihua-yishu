//
//  UserProfile.swift
//  my  app
//
//  用户资料模型
//

import Foundation

struct UserProfile: Codable {
    var nickname: String
    var avatarData: Data?  // 头像图片数据
    
    static let defaultProfile = UserProfile(nickname: "易学爱好者", avatarData: nil)
}
