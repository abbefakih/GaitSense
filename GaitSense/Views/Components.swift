import SwiftUI

struct MetricTile: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    let title: String
    let value: String
    let unit: String
    let symbol: String
    var tint: Color = GaitTheme.mint

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(GaitTheme.muted)
                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(GaitTheme.primaryText)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(unit).font(.caption2).foregroundStyle(GaitTheme.muted)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 66, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(GaitTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(GaitTheme.border, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}


/// A non-interactive measurement readout. Unlike buttons it has no pressed state,
/// disclosure indicator or button accessibility trait.
struct MetricReadout: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    let title: String
    let value: String
    let unit: String
    let symbol: String
    var tint: Color = GaitTheme.mint

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 31, height: 31)
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(GaitTheme.muted)
                Text(value)
                    .font(.system(size: 21, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(GaitTheme.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(unit)
                    .font(.system(size: 10))
                    .foregroundStyle(GaitTheme.muted)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct SectionHeading: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    let title: String; var subtitle: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.title3.bold()).foregroundStyle(GaitTheme.primaryText)
            if let subtitle { Text(subtitle).font(.caption).foregroundStyle(GaitTheme.muted) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
