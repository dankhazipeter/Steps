//
//  StepsApp.swift
//  Steps
//
//  Created by Dankházi Péter on 2024. 11. 09..
//

import SwiftUI

@main
struct StepsApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                MonthlyView() // Use the renamed MonthlyView struct
                    .tabItem {
                        Label("Havi nézet", systemImage: "calendar")
                    }

                WeeklyView() // Use the new WeeklyView struct
                    .tabItem {
                        Label("Heti nézet", systemImage: "calendar.day.timeline.leading")
                    }
                
                StepStreakView()
                    .tabItem {
                        Label("StepStreak", systemImage: "trophy")
                    }
                
                ProfileView()
                    .tabItem {
                        Label("Profil", systemImage: "person.circle")
                    }
            }
        }
    }
}

#Preview {
    TabView {
        MonthlyView(viewModel: CalendarViewModel(isPreview: true))
            .tabItem {
                Label("Havi nézet", systemImage: "calendar")
            }

        WeeklyView(viewModel: CalendarViewModel(isPreview: true))
            .tabItem {
                Label("Heti nézet", systemImage: "calendar.day.timeline.leading")
            }
        
        StepStreakView()
            .tabItem {
                Label("StepStreak", systemImage: "trophy")
            }
        
        ProfileView()
            .tabItem {
                Label("Profil", systemImage: "person.circle")
            }
    }
}
