//
//  StepStreakView.swift
//  Steps
//
//  Created by Dankházi Péter on 2025. 08. 02..
//

import SwiftUI

enum StandingType: String, CaseIterable {
    case totalPoints = "Összes pont"
    case todaySteps = "Mai lépések"
    case yesterdaySteps = "Tegnapi lépések"
}

struct StepStreakView: View {
    @StateObject private var firebaseManager = FirebaseManager.shared
    @State private var selectedStandingType: StandingType = .todaySteps
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 16) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.orange)
                    
                    Text("StepStreak")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                }
                .padding(.top, 20)
                
                // Tab selector
                Picker("Állás típusa", selection: $selectedStandingType) {
                    ForEach(StandingType.allCases, id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal, 20)
                
                // Standings
                VStack(alignment: .leading, spacing: 16) {
                    if firebaseManager.isLoading {
                        HStack {
                            Spacer()
                            VStack(spacing: 12) {
                                ProgressView()
                                    .scaleEffect(1.2)
                                Text("Betöltés...")
                                    .font(.body)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.top, 40)
                    } else {
                        ScrollView {
                            VStack(spacing: 12) {
                                ForEach(Array(currentStandings.enumerated()), id: \.offset) { index, player in
                                    HStack {
                                        // Position with medal/trophy for top 3
                                        HStack(spacing: 8) {
                                            if index == 0 {
                                                Image(systemName: "trophy.fill")
                                                    .foregroundColor(.yellow)
                                                    .font(.title3)
                                            } else if index == 1 {
                                                Image(systemName: "medal.fill")
                                                    .foregroundColor(.gray)
                                                    .font(.title3)
                                            } else if index == 2 {
                                                Image(systemName: "medal.fill")
                                                    .foregroundColor(.orange)
                                                    .font(.title3)
                                            } else {
                                                Text("\(index + 1).")
                                                    .font(.headline)
                                                    .fontWeight(.medium)
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                        .frame(width: 40, alignment: .leading)
                                        
                                        // Player name
                                        Text(player.name)
                                            .font(.headline)
                                            .foregroundColor(.primary)
                                        
                                        Spacer()
                                        
                                        // Value (steps or points)
                                        HStack(spacing: 4) {
                                            Text("\(player.value.formattedWithSeparator)")
                                                .font(.headline)
                                                .fontWeight(.bold)
                                                .foregroundColor(.primary)
                                            
                                            if selectedStandingType == .totalPoints {
                                                Text("pt")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(index < 3 ? Color(.systemGray6) : Color.clear)
                                    )
                                }
                                
                                if currentStandings.isEmpty {
                                    VStack(spacing: 12) {
                                        Image(systemName: "figure.walk")
                                            .font(.system(size: 40))
                                            .foregroundColor(.secondary)
                                        Text("Még nincsenek mai adatok")
                                            .font(.headline)
                                            .foregroundColor(.secondary)
                                        Text("Lépj egyet, hogy megjelenj a listán!")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                            .multilineTextAlignment(.center)
                                    }
                                    .padding(.top, 40)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                
                Spacer()
                
                // Refresh button
                Button(action: {
                    Task {
                        await refreshCurrentStandings()
                    }
                }) {
                    Text("Frissítés")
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
            .navigationBarHidden(true)
        }
        .onAppear {
            Task {
                await refreshCurrentStandings()
            }
        }
        .onChange(of: selectedStandingType) { _ in
            Task {
                await refreshCurrentStandings()
            }
        }
    }
    
    // Computed property to get current standings based on selected type
    private var currentStandings: [PlayerStanding] {
        switch selectedStandingType {
        case .totalPoints:
            return firebaseManager.totalPointsStandings
        case .todaySteps:
            return firebaseManager.todayStandings
        case .yesterdaySteps:
            return firebaseManager.yesterdayStandings
        }
    }
    
    // Function to refresh current standings based on selected type
    private func refreshCurrentStandings() async {
        switch selectedStandingType {
        case .totalPoints:
            await firebaseManager.fetchTotalPointsStandings()
        case .todaySteps:
            await firebaseManager.fetchTodayStandings()
        case .yesterdaySteps:
            await firebaseManager.fetchYesterdayStandings()
        }
    }
}

#Preview {
    StepStreakView()
}