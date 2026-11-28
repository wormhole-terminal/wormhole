// Whether this build carries the developer's tools (the Developer menu: Inspector, Rulers). A debug build does; a
// release build does where it was built with `WORMHOLE_DEVELOPER_TOOLS=1` (Package.swift), which a published one never is.

public enum DeveloperTools {
    public static var isOn: Bool {
        #if DEBUG || DEVELOPER_TOOLS
            true
        #else
            false
        #endif
    }
}
