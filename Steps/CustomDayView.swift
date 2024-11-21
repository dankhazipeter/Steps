//
//  CustomDayView.swift
//  Steps
//
//  Created by Dankházi Péter on 2024. 11. 10..
//


import SwiftUI
import MijickCalendarView

struct CustomDayView: DayView {
    let date: Date
    let isCurrentMonth: Bool
    let selectedDate: Binding<Date?>?
    let selectedRange: Binding<MDateRange?>?

    @EnvironmentObject var viewModel: CalendarViewModel

    func createContent() -> AnyView {
        let isFutureDate = date > Date()
        
        return AnyView(
            ZStack {
                if viewModel.stepsForDate(date) >= 10_000 && !isFutureDate {
                    // Teli kör, ha megvan a 10.000 lépés és nem jövőbeli dátum
                    Circle()
                        .fill(AppColors.fullCircleColor)
                        .frame(width: 40, height: 40)
                } else if !isFutureDate {
                    // Kör progresszív kitöltése, ha nincs meg a 10.000 lépés és nem jövőbeli dátum
                    Circle()
                        .trim(from: 0, to: CGFloat(viewModel.stepsForDate(date) / 10_000))
                        .stroke(AppColors.progressCircleColor, lineWidth: 4)
                        .frame(width: 40, height: 40)
                        .rotationEffect(.degrees(-90))
                }
                
                if isSelected() && !isFutureDate {
                    Circle()
                        .stroke(Color.blue, lineWidth: 2)
                        .frame(width: 44, height: 44)
                }
                
                createDayLabel(isFutureDate: isFutureDate)
            }
        )
    }

    func createDayLabel(isFutureDate: Bool) -> AnyView {
        let steps = viewModel.stepsForDate(date)
        let textColor: Color
        if isFutureDate {
            textColor = Color.gray.opacity(0.5)
        } else {
            textColor = (steps >= 10_000) ? .white : (isCurrentMonth ? .black : .gray)
        }
        
        return AnyView(
            Text("\(Calendar.current.component(.day, from: date))")
                .foregroundColor(textColor)
        )
    }

    func onSelection() {
        let isFutureDate = date > Date()
        if !isFutureDate {
            selectedDate?.wrappedValue = date
        }
    }

    func isSelected() -> Bool {
        if let selectedDate = selectedDate?.wrappedValue {
            return Calendar.current.isDate(date, inSameDayAs: selectedDate)
        }
        return false
    }
}
