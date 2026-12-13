import SwiftUI

extension Text {
    /// Text looked up in this module's `Localizable.strings`.
    ///
    /// SwiftUI resolves a bare string literal against the main bundle, but a
    /// Swift package keeps its strings in its own resource bundle, so every
    /// user-facing string in the app goes through this initializer.
    init(loc key: LocalizedStringKey) {
        self.init(key, tableName: nil, bundle: .module, comment: nil)
    }
}
