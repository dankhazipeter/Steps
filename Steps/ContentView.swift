import SwiftUI
import MijickCalendarView

struct ContentView: View {
    @State private var selectedDate: Date? = Date()
    @State private var selectedMonth: Date = Date()
    @StateObject var viewModel: CalendarViewModel

    init(viewModel: CalendarViewModel = CalendarViewModel()) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Lépésszámok a tetején
            HStack {
                // Összes lépés bal oldalon
                Text("\(Int(viewModel.monthlyTotalSteps))")
                    .font(.largeTitle)
                    .bold()
                    .padding(.leading, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentTransition(.numericText())
                    .transaction { t in
                        t.animation = .default
                    }

                Spacer()

                // Átlagos lépés jobb oldalon
                Text("∅ \(Int(viewModel.averageSteps(for: selectedMonth)))")
                    .font(.headline)
                    .padding(.trailing, 16)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .contentTransition(.numericText())
                    .transaction { t in
                        t.animation = .default
                    }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)

            // Hónap címke
            CustomMonthLabel(month: selectedMonth)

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

            // Frissítési gomb a naptár alatt
            Button(action: {
                viewModel.fetchStepsForCurrentMonth()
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
        }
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
}

#Preview {
    ContentView(viewModel: CalendarViewModel(isPreview: true))
}
