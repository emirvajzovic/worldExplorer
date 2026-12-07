import Foundation

public enum NavigationAction<R: Route> {
    case navigate(R)
    case present(R, PresentationStyle)
    case pop
    case popToRoot
    case dismiss
}
