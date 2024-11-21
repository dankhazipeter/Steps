//
//  EmptyMonthLabel.swift
//  Steps
//
//  Created by Dankházi Péter on 2024. 11. 10..
//


import SwiftUI
import MijickCalendarView

struct EmptyMonthLabel: View, MonthLabel {
    let month: Date
    
    var body: some View {
        EmptyView()
    }
}