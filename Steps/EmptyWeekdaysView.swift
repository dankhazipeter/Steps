//
//  EmptyWeekdaysView.swift
//  Steps
//
//  Created by Dankházi Péter on 2024. 11. 10..
//


import SwiftUI
import MijickCalendarView

struct EmptyWeekdaysView: View, WeekdaysView {
    init() {} // Nincs paraméter

    var body: some View {
        EmptyView()
    }
}
