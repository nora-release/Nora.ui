import AppKit
import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Every Hugeicon in a grid to search, as icones.js.org shows the collection: choosing one shows it
/// in the demo above and copies its case.
struct HugeiconBrowser: View {
    @Binding var selection: Hugeicon
    @State private var search = ""

    private var icons: [Hugeicon] {
        let words = search.lowercased().split(separator: " ")
        guard !words.isEmpty else { return Hugeicon.allCases }
        return Hugeicon.allCases.filter { icon in
            words.allSatisfy { icon.rawValue.contains($0) || "\(icon)".lowercased().contains($0) }
        }
    }

    var body: some View {
        let icons = icons
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                SwiftUI.Text("All Icons").font(.app(size: 20, weight: .bold)).foregroundStyle(.textPrimary)
                SwiftUI.Text("Choose one to show it above and copy its case.").font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Icon(.search01, size: .small, color: .textTertiary)
                    TextField("Search \(Hugeicon.allCases.count) icons", text: $search)
                        .textFieldStyle(.plain)
                        .font(.app(size: 13))
                    SwiftUI.Text("\(icons.count)").font(.system(size: 11, design: .monospaced)).foregroundStyle(.textTertiary)
                }
                .padding(.horizontal, 14)
                .frame(height: 40)
                Rectangle().fill(Color.themed { $0.window.cardStroke }).frame(height: 1)
                ScrollView {
                    TooltipGroup {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 4)], spacing: 4) {
                        ForEach(icons, id: \.self) { icon in
                            HugeiconCell(icon: icon, isSelected: icon == selection) {
                                selection = icon
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(".\(icon)", forType: .string)
                            }
                        }
                    }
                    .padding(12)
                    }
                }
                .frame(height: 420)
            }
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.themed { $0.content.surface }))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.themed { $0.window.cardStroke }))
        }
    }
}

private struct HugeiconCell: View {
    let icon: Hugeicon
    let isSelected: Bool
    let choose: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: choose) {
            Icon(icon, size: .middle, color: isSelected || isHovered ? .textPrimary : .textSecondary)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover }.opacity(isSelected ? 1 : isHovered ? 0.6 : 0))
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .tooltip(".\(icon)")
    }
}
