//
//  ContentView.swift
//  my  app
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    
    init() {
        // 自定义 TabBar 外观
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 1.0, green: 0.99, blue: 0.97, alpha: 1.0)
        
        // 未选中状态
        let normal = UITabBarItemAppearance()
        normal.normal.iconColor = UIColor(red: 0.70, green: 0.67, blue: 0.63, alpha: 1.0)
        normal.normal.titleTextAttributes = [
            .foregroundColor: UIColor(red: 0.70, green: 0.67, blue: 0.63, alpha: 1.0)
        ]
        // 选中状态
        normal.selected.iconColor = UIColor(red: 0.45, green: 0.35, blue: 0.25, alpha: 1.0)
        normal.selected.titleTextAttributes = [
            .foregroundColor: UIColor(red: 0.45, green: 0.35, blue: 0.25, alpha: 1.0)
        ]
        
        appearance.stackedLayoutAppearance = normal
        appearance.inlineLayoutAppearance = normal
        appearance.compactInlineLayoutAppearance = normal
        
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                DivinationMainView()
            }
            .tabItem {
                Image(systemName: selectedTab == 0 ? "sparkles" : "sparkles")
                Text("起卦")
            }
            .tag(0)
            
            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Image(systemName: selectedTab == 1 ? "person.fill" : "person")
                Text("我的")
            }
            .tag(1)
        }
        .tint(Color(red: 0.45, green: 0.35, blue: 0.25))
    }
}

#Preview {
    ContentView()
}
