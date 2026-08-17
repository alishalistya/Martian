//
//  PageSlider.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 13/08/26.
//

import SwiftUI

struct PageSlider: View {
    let total: Int
    let current: Int
    var activeColor: Color = Color(red: 0.42, green: 0.86, blue: 0.55)
    var inactiveColor: Color = Color.white.opacity(0.25)
    var dotSize: CGFloat = 6
    var activeDotSize: CGFloat = 8
    var spacing: CGFloat = 8

    @Environment(\.layoutScale) private var scale

    var body: some View {
        HStack(spacing: scale(spacing)) {
            ForEach(1...max(total, 1), id: \.self) { page in
                let diameter = scale(page == current ? activeDotSize : dotSize)

                Circle()
                    .fill(page == current ? activeColor : inactiveColor)
                    .frame(width: diameter, height: diameter)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: current)
    }
}

#Preview {
    PageSlider(total: 5, current: 3)
        .padding()
        .background(Color.black)
        .measureViewport()
}
