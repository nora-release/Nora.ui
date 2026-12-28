import AppKit
import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// The examples window: the controls in a sidebar, the chosen one's page beside it, and the
/// theme and appearance it is drawn in.
struct ExamplesView: View {
    @State private var example: Example
    @State private var themeID = Theme.current.id
    @State private var appearance = Appearance.system

    init(initial: Example) {
        _example = State(initialValue: initial)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(Color.separatorLine).frame(width: 1)
            ScrollView {
                example.page
                    .padding(.horizontal, 40)
                    .padding(.top, 48)
                    .padding(.bottom, 40)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.themed { $0.window.background })
        }
        .ignoresSafeArea()
        .id(themeID)
        .onChange(of: themeID) { _, id in Theme.select(id) }
        .onChange(of: appearance, initial: true) { _, appearance in NSApp.appearance = appearance.nsAppearance }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(ExampleCategory.allCases.filter { !$0.examples.isEmpty }) { category in
                        VStack(alignment: .leading, spacing: 2) {
                            SwiftUI.Text(category.rawValue)
                                .font(.app(size: 11, weight: .semibold))
                                .foregroundStyle(.textTertiary)
                                .padding(.horizontal, 10)
                                .padding(.bottom, 4)
                            ForEach(category.examples) { item in
                                SidebarRow(example: item, isSelected: item == example) { example = item }
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.top, 52)
                .padding(.bottom, 14)
            }
            .scrollIndicators(.never)
            settings
                .padding(.horizontal, 10)
                .padding(.vertical, 14)
        }
        .frame(width: 220)
        .background(Color.themed { $0.window.sidebar })
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("Theme").font(.app(size: 11, weight: .semibold)).foregroundStyle(.textTertiary)
            Tabs(items: Theme.all.map { TabsItem(key: $0.id, label: $0.name) }, activeKey: $themeID, size: .small)
            SwiftUI.Text("Appearance").font(.app(size: 11, weight: .semibold)).foregroundStyle(.textTertiary)
            Tabs(items: Appearance.allCases.map { TabsItem(key: $0, label: $0.title) }, activeKey: $appearance, size: .small)
        }
        .padding(.horizontal, 6)
    }
}

private struct SidebarRow: View {
    let example: Example
    let isSelected: Bool
    let select: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: select) {
            HStack(spacing: 8) {
                Icon(example.icone, size: .small)
                SwiftUI.Text(example.title).font(.app(size: 13, weight: isSelected ? .semibold : .regular))
                Spacer(minLength: 0)
            }
            .foregroundStyle(isSelected ? .textPrimary : .textSecondary)
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.themed { $0.window.sidebarRowHighlight }.opacity(isSelected ? 1 : isHovered ? 0.5 : 0))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

enum Appearance: CaseIterable, Hashable {
    case system
    case light
    case dark

    var title: String {
        switch self {
        case .system: "Auto"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}
