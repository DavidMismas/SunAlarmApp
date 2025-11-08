//
//  RotatingSunView.swift
//  Sunraise
//
//  Created by David Mišmaš on 8. 11. 25.
//

import SwiftUI

struct RotatingSunView: View {
    var body: some View {
        Image(systemName: "sun.max")
            .font(.system(size: 50))
            .foregroundStyle(Color.orange)
            .symbolEffect(.breathe)
            
    }
}

#Preview {
    RotatingSunView()
}
