//
//  MainTabView.swift
//  Controllers
//
//  Created by 강동영 on 2023/08/23.
//

import UIKit
import SwiftUI

struct MainTabView: View {
    @State private var selection: TabType = MainTabView.initialTab

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                ZStack {
                    ControllerView()
                        .opacity(selection == .controlelr ? 1 : 0)
                        .allowsHitTesting(selection == .controlelr)
                        .accessibilityHidden(selection != .controlelr)
                    SettingViewRepresentable()
                        .opacity(selection == .setting ? 1 : 0)
                        .allowsHitTesting(selection == .setting)
                        .accessibilityHidden(selection != .setting)
                    if selection == .tester { TesterView() }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack(spacing: 0) {
                    ForEach(TabType.allCases, id: \.self) { tab in
                        Button { selection = tab } label: {
                            Group {
                                if proxy.size.width > proxy.size.height {
                                    HStack(spacing: 9) { tabLabel(tab) }
                                } else {
                                    VStack(spacing: 5) { tabLabel(tab) }
                                }
                            }
                            .font(.caption.weight(selection == tab ? .semibold : .regular))
                            .foregroundColor(selection == tab ? Color.accentColor : AppTheme.muted)
                            .frame(maxWidth: .infinity, minHeight: proxy.size.width > proxy.size.height ? 44 : 58)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(tab.title)
                        .accessibilityIdentifier("tab.\(tab.rawValue)")
                        .accessibilityAddTraits(selection == tab ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 12)
                .background(AppTheme.card.overlay(alignment: .top) { Divider().opacity(0.35) }
                    .ignoresSafeArea(edges: [.bottom, .horizontal]))
            }
        }
        .tint(.accentColor)
        .background(AppTheme.background.ignoresSafeArea())
    }

    @ViewBuilder private func tabLabel(_ tab: TabType) -> some View {
        Image(systemName: selection == tab ? tab.selectedImage : tab.deSelectedImage)
            .font(.system(size: 22, weight: .medium)).accessibilityHidden(true)
            .foregroundColor(selection == tab && tab == .tester ? AppTheme.mint : nil)
        Text(tab.title)
    }
}

extension MainTabView {
    /// 앱을 켰을 때 보이는 탭. DEBUG 에서는 스크린샷용 실행 인자(`-ACTab`)로 바꿀 수 있다.
    private static var initialTab: TabType {
        #if DEBUG
        switch ScreenshotFixture.initialTab {
        case "tester": return .tester
        case "setting": return .setting
        default: break
        }
        #endif
        return .controlelr
    }

    enum TabType: String, CaseIterable {
        case controlelr = "controller"
        case tester
        case setting
        
        var title: String {
            switch self {
            case .controlelr:
                return "Controller".localized
            
            case .tester:
                return "Tester".localized
            
            case .setting:
                return "Setting".localized
            }
        }
        
        var deSelectedImage: String {
            switch self {
            case .controlelr:
                return "gamecontroller"
            
                
            case .tester:
                if #available(iOS 16.0, *) { return "list.bullet.clipboard" }
                return "doc.text"

            case .setting:
                return "gearshape"
            }
        }
        
        var selectedImage: String {
            switch self {
            case .controlelr:
                return "gamecontroller.fill"
            
            case .tester:
                if #available(iOS 16.0, *) { return "list.bullet.clipboard.fill" }
                return "doc.text.fill"

            case .setting:
                return "gearshape.fill"
            }
        }
    }
}

#Preview {
    MainTabView()
}
