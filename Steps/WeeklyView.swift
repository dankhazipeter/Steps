import SwiftUI
import Charts // Import Charts framework

struct WeeklyView: View {
    @StateObject var viewModel: CalendarViewModel
    @State private var currentWeekStartDate: Date = Calendar.current.date(from: Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())) ?? Date()
    @State private var isAnimating: Bool = false // <-- Add this state variable

    // Initialize with a ViewModel, defaulting to a new instance
    init(viewModel: CalendarViewModel = CalendarViewModel()) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    // Calculate the dates for the current week
    private var daysOfWeek: [Date] {
        (0..<7).compactMap { dayOffset in
            Calendar.current.date(byAdding: .day, value: dayOffset, to: currentWeekStartDate)
        }
    }

    // Format the week range string
    private var weekRangeString: String {
        let calendar = Calendar.current
        guard let endDate = calendar.date(byAdding: .day, value: 6, to: currentWeekStartDate) else {
            return "Hiba"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "hu_HU")
        
        let startMonth = calendar.component(.month, from: currentWeekStartDate)
        let endMonth = calendar.component(.month, from: endDate)

        // Format based on whether the week spans across months
        if startMonth == endMonth {
            formatter.dateFormat = "yyyy. MMMM d."
            let startDayString = formatter.string(from: currentWeekStartDate)
            formatter.dateFormat = "d."
            let endDayString = formatter.string(from: endDate)
            return "\(startDayString) - \(endDayString)"
        } else {
            formatter.dateFormat = "yyyy. MMM d."
            let startDayString = formatter.string(from: currentWeekStartDate)
            let endDayString = formatter.string(from: endDate)
            return "\(startDayString) - \(endDayString)"
        }
    }
    
    // Get the short day name (e.g., "Hét")
    private func shortDayName(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "hu_HU")
        formatter.dateFormat = "EEE" // Use "EEE" for short day name like "Hét", "Kedd", "Sze"
        return formatter.string(from: date).capitalized // Capitalize for consistency
    }

    // Helper function to check if data exists for the week
    private func needsFetching(for weekStartDate: Date) -> Bool {
        // Don't fetch in preview mode
        guard !viewModel.isPreview else { return false }
        
        let calendar = Calendar.current
        for i in 0..<7 {
            if let date = calendar.date(byAdding: .day, value: i, to: weekStartDate) {
                let dateKey = calendar.startOfDay(for: date)
                // Check if the key exists in the dictionary
                if viewModel.stepsData[dateKey] == nil {
                    print("Data missing for \(dateKey), fetching needed for week starting \(weekStartDate)") // Debug log
                    // If data for any day in the week is missing, fetch is needed
                    return true
                }
            }
        }
        // Data exists for all days in the week
        print("Data already exists for week starting \(weekStartDate)") // Debug log
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Weekly Summary Row (Updated with Trend Arrow)
            HStack {
                // Total steps on the left (existing code)
                Text("\(Int(viewModel.totalSteps(forWeekStarting: currentWeekStartDate)))")
                    .font(.largeTitle)
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentTransition(.numericText())
                    .transaction { t in
                        t.animation = .default
                    }

                Spacer()

                // Average steps and trend arrow on the right
                HStack(spacing: 4) { // Add spacing between text and arrow
                    Text("∅ \(Int(viewModel.averageSteps(forWeekStarting: currentWeekStartDate)))")
                        .font(.headline)
                        // .frame(maxWidth: .infinity, alignment: .trailing) // Remove frame from here
                        .contentTransition(.numericText())
                        .transaction { t in
                            t.animation = .default
                        }
                    
                    // Add the trend arrow image
                    Image(systemName: weeklyAverageTrendImageName())
                        .foregroundColor(weeklyAverageTrendColor())
                        // .padding(.trailing, 0) // Adjust padding if needed
                }
                .frame(maxWidth: .infinity, alignment: .trailing) // Apply frame to the inner HStack

            }
            .padding(.horizontal) // Match MonthlyView padding
            .padding(.top) // Add top padding like in MonthlyView

            // Week navigation and range display (Adjusted Animation Timing)
            HStack {
                Button(action: {
                    let newWeekStartDate = Calendar.current.date(byAdding: .weekOfYear, value: -1, to: currentWeekStartDate) ?? currentWeekStartDate
                    if needsFetching(for: newWeekStartDate) {
                        viewModel.fetchSteps(forWeekStarting: newWeekStartDate)
                    }
                    isAnimating = true // Hide text immediately
                    // Animate bars
                    withAnimation(.easeInOut(duration: 0.2)) {
                        currentWeekStartDate = newWeekStartDate
                    }
                    // Schedule text reveal precisely after 0.2 seconds
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        // isAnimating = false // This will trigger the text animation via .animation modifier
                        isAnimating = false
                    }
                }) {
                    Image(systemName: "chevron.left")
                }
                .padding(.leading)

                Spacer()

                Text(weekRangeString)
                    .font(.title2) // Changed from .headline to .title2

                Spacer()

                Button(action: {
                    let newWeekStartDate = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: currentWeekStartDate) ?? currentWeekStartDate
                    if needsFetching(for: newWeekStartDate) {
                        viewModel.fetchSteps(forWeekStarting: newWeekStartDate)
                    }
                    isAnimating = true // Hide text immediately
                    // Animate bars
                    withAnimation(.easeInOut(duration: 0.2)) {
                        currentWeekStartDate = newWeekStartDate
                    }
                    // Schedule text reveal precisely after 0.2 seconds
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                       // isAnimating = false // This will trigger the text animation via .animation modifier
                        isAnimating = false
                    }
                }) {
                    Image(systemName: "chevron.right")
                }
                .padding(.trailing)
            }

            // Bar Chart for weekly steps
            Chart {
                // Add the 10,000 steps goal line
                RuleMark(y: .value("Cél", 10000))
                    .foregroundStyle(.green) // Style the goal line
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [5])) // Make it dashed
                    .annotation(position: .top, alignment: .leading) {
                        Text("Cél: 10k")
                            .font(.caption)
                            .foregroundColor(.green)
                            .padding(.leading, 4)
                    }

                // Use enumerated() to get index and date, identify by index
                ForEach(Array(daysOfWeek.enumerated()), id: \.offset) { index, date in
                    let steps = viewModel.stepsForDate(date)
                    // Create a BarMark for each day
                    BarMark(
                        x: .value("Nap", shortDayName(for: date)), // Still use day name for X-axis label
                        y: .value("Lépés", steps > 0 ? steps : 0)
                    )
                    .foregroundStyle(Color.blue.gradient) // Style the bar
                    .annotation(position: .top, alignment: .center) {
                        // Only create the Text view if steps > 0
                        if steps > 0 {
                            Text("\(Int(steps))")
                                .font(.system(size: 9)) // Changed from .footnote to .system(size: 9)
                                .foregroundColor(.gray)
                                .opacity(isAnimating ? 0 : 1)
                                .rotation3DEffect(
                                    .degrees(isAnimating ? -90 : 0),
                                    axis: (x: 1.0, y: 0.0, z: 0.0),
                                    anchor: .bottom
                                )
                                // Specify duration for text animation
                                .animation(.easeInOut(duration: 0.2), value: isAnimating) // <-- Changed duration back to 0.2
                        }
                    }
                }
            }
            .chartYAxis {
                // Remove labels and ticks from Y-axis, keep the axis line implicitly
                 AxisMarks(position: .leading) { _ in 
                    // AxisTick() // Removed ticks
                    // AxisValueLabel() // Removed labels
                 }
            }
            .chartXAxis {
                 // Use day names on X-axis
                 AxisMarks(values: .automatic) { value in
                     AxisGridLine() // Keep X-axis grid lines for day separation
                     AxisTick()     
                     AxisValueLabel() 
                 }
             }
            .frame(height: 250) // Set a fixed height for the chart
            .padding(.horizontal)

            // Conditional message for reaching 100k steps
            if viewModel.totalSteps(forWeekStarting: currentWeekStartDate) >= 100000 {
                Text("Krisi szint teljesítve, most már vele is versenyezhetsz! 🎉")
                    .font(.subheadline)
                    .foregroundColor(.green)
                    .padding(.horizontal)
                    .padding(.top, 8) // Add some space above the text
            }
            
            Spacer() // Pushes content to the top
            
            // Frissítési gomb a heti nézet alatt
            Button(action: {
                viewModel.fetchSteps(forWeekStarting: currentWeekStartDate)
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
            .padding(.bottom, 16)

        }
        .onAppear {
            // Fetch data when the view appears
            viewModel.requestHealthKitAuthorization()
            // Fetch steps for the entire week's range (optional optimization)
            // For now, viewModel.stepsForDate will fetch individually if needed
        }
    }

    // MARK: - Trend Helpers

    private var previousWeekStartDate: Date {
        Calendar.current.date(byAdding: .weekOfYear, value: -1, to: currentWeekStartDate) ?? currentWeekStartDate
    }

    private func weeklyAverageTrendImageName() -> String {
        let currentAverage = viewModel.averageSteps(forWeekStarting: currentWeekStartDate)
        // Ensure previous week's data is potentially fetched/available
        let previousAverage = viewModel.averageSteps(forWeekStarting: previousWeekStartDate)

        // Avoid showing trend if previous average is 0 (likely no data or start)
        guard previousAverage > 0 else { return "minus" }

        if currentAverage > previousAverage {
            return "arrow.up.right"
        } else if currentAverage < previousAverage {
            return "arrow.down.right"
        } else {
            return "minus"
        }
    }

    private func weeklyAverageTrendColor() -> Color {
        let currentAverage = viewModel.averageSteps(forWeekStarting: currentWeekStartDate)
        let previousAverage = viewModel.averageSteps(forWeekStarting: previousWeekStartDate)

        // Avoid coloring trend if previous average is 0
        guard previousAverage > 0 else { return .gray }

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
    // Provide a ViewModel for the preview, using isPreview flag
    WeeklyView(viewModel: CalendarViewModel(isPreview: true))
}
