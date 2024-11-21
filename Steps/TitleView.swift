//
//  TitleView.swift
//  Steps
//
//  Created by Dankházi Péter on 2024. 11. 10..
//


import SwiftUI

struct TitleView: View {
    var body: some View {
        VStack(spacing: 0) {
            Text("Válaszd ki a dátumot")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)

            Spacer().frame(height: 17)

            Text("Itt lehet egy rövid leírás vagy alcím.")
                .font(.system(size: 16))
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 50)

            Spacer().frame(height: 28)

            HStack(spacing: 12) {
                createButton("$114-", color: .green)
                createButton("$161-", color: .orange)
                createButton("$175+", color: .red)
            }
        }
    }

    func createButton(_ text: String, color: Color) -> some View {
        Button(action: {}) {
            Text(text)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 76, height: 36)
                .background(color)
                .cornerRadius(7)
        }
    }
}