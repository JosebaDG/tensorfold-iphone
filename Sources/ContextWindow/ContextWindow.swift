import Foundation

/// Conversation window passed to `tf_qwen4_open` as `context`.
/// The header takes a `size_t` and states no maximum, so the menu is not capped.
/// 4096 is the default: nothing stored keeps the size the app used when this was fixed.
/// 16384 is offered and has not been measured on the 12 GB phone.
public enum ContextWindow {
    public static let defaultsKey = "tf.contextTokens"
    public static let defaultTokens = 4096
    public static let choices = [4096, 8192, 12288, 16384]

    /// A stored size the menu offers, or `defaultTokens` when the stored value is missing or not a choice.
    public static func resolved(_ stored: Int) -> Int {
        choices.contains(stored) ? stored : defaultTokens
    }
}
