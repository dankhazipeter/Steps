import SwiftUI
import MijickCalendarView

extension Int {
    var formattedWithSeparator: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = " "
        formatter.usesGroupingSeparator = true
        return formatter.string(from: NSNumber(value: self)) ?? String(self)
    }
}

extension Double {
    var formattedWithSeparator: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = " "
        formatter.usesGroupingSeparator = true
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: self)) ?? String(format: "%.0f", self)
    }
}

struct MonthlyView: View {
    @State private var selectedDate: Date? = Date()
    @State private var selectedMonth: Date = {
        let calendar = Calendar.current
        let today = Date()
        return calendar.date(from: calendar.dateComponents([.year, .month], from: today)) ?? today
    }()
    @StateObject var viewModel: CalendarViewModel

    init(viewModel: CalendarViewModel = CalendarViewModel()) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Lépésszámok a tetején
            HStack {
                // Összes lépés bal oldalon
                Text("\(Int(viewModel.totalSteps(for: selectedMonth)))")
                    .font(.largeTitle)
                    .bold()
                    .padding(.leading, 0)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentTransition(.numericText())
                    .transaction { t in
                        t.animation = .default
                    }

                Spacer()

                // Az aktuális havi átlag kiírása, ha az aktuális hónapban vagyunk
                if Calendar.current.isDate(selectedMonth, equalTo: Date(), toGranularity: .month) {
                    Text("∅ \(Int(viewModel.averageSteps(for: selectedMonth, includeFullMonth: true)))")
                        .font(.headline)
                        .padding(.trailing, 4)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .contentTransition(.numericText())
                        .transaction { t in
                            t.animation = .default
                        }
                }
                
                // Átlagos lépés jobb oldalon
                HStack {
                    Text("∅ \(Int(viewModel.averageSteps(for: selectedMonth)))")
                        .font(.headline)
                        .padding(.trailing, 4)
                    Image(systemName: averageTrendImageName())
                        .foregroundColor(averageTrendColor())
                        .padding(.trailing, 0)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .contentTransition(.numericText())
                .transaction { t in
                    t.animation = .default
                }
            }
            .padding(.horizontal)
            .padding(.top, 16)

            // Hónap címke és navigáció
            HStack {
                Button(action: {
                    // Hónap visszaléptetése
                    selectedMonth = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
                    viewModel.fetchSteps(for: selectedMonth)
                }) {
                    Image(systemName: "chevron.left")
                }
                .padding(.leading, 16)

                Spacer()

                CustomMonthLabel(month: selectedMonth)

                Spacer()

                Button(action: {
                    // Hónap előreléptetése
                    selectedMonth = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
                    viewModel.fetchSteps(for: selectedMonth)
                }) {
                    Image(systemName: "chevron.right")
                }
                .padding(.trailing, 16)
            }

            // Napok betűi
            WeekdayLabelsView()

            // Naptár nézet
            MCalendarView(selectedDate: $selectedDate, selectedRange: nil, configBuilder: configureCalendar)
                .padding(.horizontal, 24)
                .scrollDisabled(true)
                .fixedSize(horizontal: false, vertical: true)
                .environmentObject(viewModel)
                .onAppear {
                    viewModel.requestHealthKitAuthorization()
                    viewModel.fetchSteps(for: selectedMonth)
                }

            Spacer().frame(height: 24)

            // Kiválasztott nap és lépésszám megjelenítése
            if let selectedDate = selectedDate {
                VStack {
                    Text("Kiválasztott dátum: \(formattedDate(selectedDate))")
                        .font(.headline)
                    Text("Lépésszám: \(Int(viewModel.stepsForDate(selectedDate)))")
                        .font(.subheadline)
                }
                .padding()
            } else {
                Text("Válassz egy napot a naptárban")
                    .font(.subheadline)
                    .padding()
            }

            Spacer()
            
            // Szükséges napi átlag a 10.000-es célhoz
            if Calendar.current.isDate(selectedMonth, equalTo: Date(), toGranularity: .month) {
                let requiredAverage = viewModel.requiredDailyAverageToReachGoal(for: selectedMonth)
                let fullMonthAverage = viewModel.averageSteps(for: selectedMonth, includeFullMonth: true)
                let isAheadOfGoal = fullMonthAverage >= 10_000
                
                VStack(spacing: 4) {
                    Text("A 10.000-es havi átlag eléréséhez:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(Int(requiredAverage).formattedWithSeparator)
                            .font(.title2)
                            .bold()
                            .foregroundColor(isAheadOfGoal ? .green : .primary)
                        
                        Text("lépés/nap a hónap hátralévő napjaiban")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    if isAheadOfGoal {
                        Text("Jó hír! Már elérted a havi célodat!")
                            .font(.caption)
                            .foregroundColor(.green)
                            .padding(.top, 4)
                    }
                }
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal, 24)
            }

            // Frissítési gomb a naptár alatt
            Button(action: {
                viewModel.fetchSteps(for: selectedMonth)
                viewModel.syncTodayAndYesterdayToFirebase()
            }) {
                Text("Adatok frissítése")
                    .font(.headline)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }.padding(.bottom, 16)
    }

    private func configureCalendar(_ config: CalendarConfig) -> CalendarConfig {
        config
            .monthsTopPadding(0)
            .monthsBottomPadding(0)
            .daysHorizontalSpacing(1)
            .daysVerticalSpacing(3)
            .startMonth(selectedMonth)
            .endMonth(selectedMonth)
            .monthLabel(EmptyMonthLabel.init)
            .weekdaysView(EmptyWeekdaysView.init)
            .dayView { date, isCurrentMonth, selectedDateBinding, _ in
                CustomDayView(
                    date: date,
                    isCurrentMonth: isCurrentMonth,
                    selectedDate: selectedDateBinding,
                    selectedRange: nil
                )
            }
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.locale = Locale(identifier: "hu_HU")
        return formatter.string(from: date)
    }

    private func averageTrendImageName() -> String {
        let calendar = Calendar.current
        guard let previousMonthDate = calendar.date(byAdding: .month, value: -1, to: selectedMonth) else {
            return "minus"
        }
        let currentAverage = viewModel.averageSteps(for: selectedMonth)
        let previousAverage = viewModel.averageSteps(for: previousMonthDate)

        if currentAverage > previousAverage {
            return "arrow.up.right"
        } else if currentAverage < previousAverage {
            return "arrow.down.right"
        } else {
            return "minus"
        }
    }

    private func averageTrendColor() -> Color {
        let calendar = Calendar.current
        guard let previousMonthDate = calendar.date(byAdding: .month, value: -1, to: selectedMonth) else {
            return .gray
        }
        let currentAverage = viewModel.averageSteps(for: selectedMonth)
        let previousAverage = viewModel.averageSteps(for: previousMonthDate)

        if currentAverage > previousAverage {
            return .green
        } else if currentAverage < previousAverage {
            return .red
        } else {
            return .gray
        }
    }
}

#Preview {
    MonthlyView(viewModel: CalendarViewModel(isPreview: true))
}
