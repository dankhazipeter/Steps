//
//  FirebaseManager.swift
//  Steps
//
//  Created by Dankházi Péter on 2025. 08. 02..
//

import Foundation

struct PlayerStanding {
    let name: String
    let value: Int // Points
    let userId: String
}

class FirebaseManager: ObservableObject {
    static let shared = FirebaseManager()
    
    @Published var totalPointsStandings: [PlayerStanding] = []
    @Published var isLoading: Bool = false
    
    private init() {}
    
    // Fetch total points standings from API
    func fetchTotalPointsStandings() async {
        DispatchQueue.main.async {
            self.isLoading = true
        }
        
        do {
            let leaderboardResponse = try await APIManager.shared.fetchLeaderboard()
            
            // Convert API response to PlayerStanding format
            let standings = leaderboardResponse.data.map { entry in
                PlayerStanding(name: entry.name, value: entry.points, userId: "")
            }
            
            DispatchQueue.main.async {
                self.totalPointsStandings = standings
                self.isLoading = false
            }
        } catch {
            print("Error fetching leaderboard from API: \(error)")
            DispatchQueue.main.async {
                self.isLoading = false
            }
        }
    }
}