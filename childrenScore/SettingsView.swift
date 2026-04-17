//
//  SettingsView.swift
//  childrenScore
//

import SwiftUI

struct SettingsView: View {
    let userName: String
    let onPersonalSettingsTap: () -> Void
    let onAddMemberTap: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.2))
                        .frame(width: 72, height: 72)
                    Image(systemName: "person.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.blue)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(userName)
                        .font(.title3.bold())
                        .foregroundStyle(.black)
                    Text("家庭管理员")
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                }
                
                Spacer()
            }
            .padding()
            .background(Color.white.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            
            Button(action: onPersonalSettingsTap) {
                settingsRow(title: "个人设置", icon: "person.crop.circle", color: .blue)
            }
            
            Button(action: onAddMemberTap) {
                settingsRow(title: "成员添加", icon: "person.badge.plus", color: .green)
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(20)
        .background(Color.black.ignoresSafeArea())
    }
    
    private func settingsRow(title: String, icon: String, color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(color)
            
            Text(title)
                .fontWeight(.medium)
                .foregroundStyle(.black)
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.gray)
        }
        .padding()
        .background(Color.white.opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    SettingsView(
        userName: "白马",
        onPersonalSettingsTap: {},
        onAddMemberTap: {}
    )
}
