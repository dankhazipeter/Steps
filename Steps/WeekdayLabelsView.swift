//
//  WeekdayLabelsView.swift
//  Steps
//
//  Created by Dankházi Péter on 2024. 11. 10..
//


import SwiftUI

struct WeekdayLabelsView: View {
    let weekDayNames = ["H", "K", "Sz", "Cs", "P", "Sz", "V"]
    
    var body: some View {
        HStack(spacing: 1) {
            ForEach(weekDayNames.indices, id: \.self) { index in
                Text(weekDayNames[index])
                    .font(.subheadline)
                    .foregroundColor(Color.gray.opacity(0.5)) // Halványabb szürke szín
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
        .background(Color.gray.opacity(0.05))
    }
}

#Preview {
    ContentView()
}
