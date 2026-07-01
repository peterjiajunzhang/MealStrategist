import SwiftUI
import UIKit

extension UIApplication {
    /// 收起当前第一响应者的键盘
    func dismissKeyboard() {
        sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}

extension View {
    /// 滑动列表时交互收起键盘；点击其他区域时收起键盘（不影响按钮、标签等子控件）
    func dismissKeyboardOnInteraction() -> some View {
        scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(
                TapGesture().onEnded { _ in
                    UIApplication.shared.dismissKeyboard()
                }
            )
    }
}
