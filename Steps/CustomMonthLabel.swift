//
//  CustomMonthLabel.swift
//  Steps
//
//  Created by Dankházi Péter on 2024. 11. 10..
//


import SwiftUI
import MijickCalendarView

struct CustomMonthLabel: View, MonthLabel {
    let month: Date

    var body: some View {
        Text(monthFormatter.string(from: month).lowercased())
            .font(.title2)
            .padding()
    }

    private var monthFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy. MMMM"
        formatter.locale = Locale(identifier: "hu_HU") // Magyar lokalizáció
        return formatter
    }
}

#Preview {
    CustomMonthLabel(
        month: Date()
    )
}
