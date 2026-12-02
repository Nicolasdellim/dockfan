//
//  Brand.swift
//  Dockfan
//
//  Dockfan's mark and logo. The editor itself is drawn with Droppy's own
//  settings chrome (DroppyKit), so it follows the system appearance.
//

import SwiftUI

enum Brand {
    static let ink = Color(red: 0.043, green: 0.047, blue: 0.063)        // window
    static let surface = Color(red: 0.075, green: 0.078, blue: 0.098)    // panels
    static let raised = Color.white.opacity(0.055)                       // cards on a panel
    static let hairline = Color.white.opacity(0.09)
    static let highlight = Color.white.opacity(0.16)
    static let text = Color.white.opacity(0.94)
    static let secondary = Color.white.opacity(0.58)
    static let tertiary = Color.white.opacity(0.36)

    static let ember = Color(red: 1.0, green: 0.55, blue: 0.29)          // the glow
    static let emberDeep = Color(red: 0.89, green: 0.36, blue: 0.20)
    static let emberGradient = LinearGradient(colors: [Color(red: 1.0, green: 0.63, blue: 0.38), emberDeep],
                                              startPoint: .topLeading, endPoint: .bottomTrailing)
    static let success = Color(red: 0.36, green: 0.84, blue: 0.55)

    static let radius: CGFloat = 16
    static let smallRadius: CGFloat = 10
}

// MARK: - Logo

/// The Dockfan mark: three glass tiles stacked like a Dock stack, the front
/// one carrying the four-square app grid, lit orange from behind.
struct DockfanMark: View {
    var size: CGFloat = 64
    /// Draw the outer rounded tile behind the stack, as on the app icon.
    var withTile = true

    var body: some View {
        let s = size
        ZStack {
            if withTile {
                RoundedRectangle(cornerRadius: s * 0.235, style: .continuous)
                    .fill(LinearGradient(colors: [Color(white: 0.17), Color(red: 0.06, green: 0.065, blue: 0.08)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        RoundedRectangle(cornerRadius: s * 0.235, style: .continuous)
                            .strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.08), Brand.ember.opacity(0.9)],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing),
                                          lineWidth: max(0.5, s * 0.008))
                    )
                    .shadow(color: Brand.ember.opacity(0.35), radius: s * 0.08, x: s * 0.04, y: s * 0.05)
            }
            Group {
                card(s).offset(x: s * 0.15, y: -s * 0.12).opacity(0.7)
                card(s).offset(x: s * 0.06, y: -s * 0.045).opacity(0.85)
                card(s, front: true).offset(x: -s * 0.05, y: s * 0.04)
            }
            .scaleEffect(withTile ? 1 : 1.25)
        }
        .frame(width: s, height: s)
        .accessibilityHidden(true)
    }

    private func card(_ s: CGFloat, front: Bool = false) -> some View {
        let side = s * 0.36
        return RoundedRectangle(cornerRadius: side * 0.26, style: .continuous)
            .fill(LinearGradient(colors: [Color(white: front ? 0.42 : 0.30), Color(red: 0.20, green: 0.17, blue: 0.17)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(
                RoundedRectangle(cornerRadius: side * 0.26, style: .continuous)
                    .fill(LinearGradient(colors: [.clear, Brand.ember.opacity(0.45)], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: side * 0.26, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05), Brand.ember.opacity(0.8)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                                  lineWidth: max(0.5, s * 0.006))
            )
            .overlay {
                if front { grid(side) }
            }
            .frame(width: side, height: side)
            .rotationEffect(.degrees(4))
            .shadow(color: .black.opacity(0.35), radius: s * 0.02, x: 0, y: s * 0.015)
    }

    private func grid(_ side: CGFloat) -> some View {
        let cell = side * 0.2, gap = side * 0.06
        return VStack(spacing: gap) {
            HStack(spacing: gap) { dot(cell); dot(cell) }
            HStack(spacing: gap) { dot(cell); dot(cell) }
        }
    }

    private func dot(_ cell: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cell * 0.28, style: .continuous)
            .fill(LinearGradient(colors: [.white, Color(white: 0.85)], startPoint: .top, endPoint: .bottom))
            .frame(width: cell, height: cell)
            .shadow(color: .white.opacity(0.35), radius: cell * 0.2)
    }
}

// MARK: - Logo picture

/// The droplet's logo, the picture itself, with the drawn mark as a fallback.
struct DockfanLogo: View {
    var size: CGFloat = 64

    private static let image: NSImage? = {
        let bundle = Bundle(for: DockfanDroplet.self)
        let url = bundle.url(forResource: "Logo", withExtension: "png", subdirectory: "Assets")
            ?? bundle.url(forResource: "Logo", withExtension: "png")
        return url.flatMap(NSImage.init(contentsOf:))
    }()

    var body: some View {
        if let image = Self.image {
            // The picture has black corners: clip them to the tile's curve.
            Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.2, style: .continuous))
        } else {
            DockfanMark(size: size)
        }
    }
}
