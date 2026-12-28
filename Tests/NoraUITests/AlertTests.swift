import SwiftUI
import Testing
@testable import NoraUI

@MainActor
@Suite("Alert")
struct AlertTests {
    @Test("takes LobeHub UI's defaults")
    func defaults() {
        let alert = Alert(title: "Saved")
        #expect(alert.type == .info)
        #expect(alert.variant == .soft)
        #expect(!alert.closable)
        #expect(alert.showIcon)
        #expect(!alert.colorfulText)
        #expect(alert.detailText == "Show Details")
        #expect(alert.radius == 8)
        #expect(Alert(title: "Saved", banner: true).radius == 0)
    }

    @Test("an action or detail built with if is there only while its condition holds")
    func optionalContent() {
        let shown = true
        let hidden = false
        let with = Alert(title: "a") {
            if shown { SwiftUI.Text("Retry") }
        } extra: {
            if shown { SwiftUI.Text("detail") }
        }
        let without = Alert(title: "a") {
            if hidden { SwiftUI.Text("Retry") }
        } extra: {
            if hidden { SwiftUI.Text("detail") }
        }
        #expect(with.hasAction && with.hasExtra)
        #expect(!without.hasAction && !without.hasExtra)
        #expect(!Alert(title: "a").hasAction)
    }

    @Test("folds the detail in unless it is isolated")
    func extraPlacement() {
        let folded = Alert(title: "a", extra: { SwiftUI.Text("detail") })
        let isolated = Alert(title: "a", extraIsolate: true) { SwiftUI.Text("detail") }
        #expect(folded.integratedExtra)
        #expect(!isolated.integratedExtra)
    }

    @Test("gives each tone LobeHub UI's icon and wash")
    func tones() {
        #expect(AlertType.success.icon == .checkmarkCircle02)
        #expect(AlertType.info.icon == .informationCircle)
        #expect(AlertType.warning.icon == .alert02)
        #expect(AlertType.secondary.icon == .alert02)
        #expect(AlertType.error.icon == .cancelCircle)
        #expect(AlertType.error.washOpacity == 0.05)
        #expect(AlertType.secondary.washOpacity == 0.04)
        #expect(AlertType.error.borderOpacity == 0.14)
        #expect(AlertType.secondary.borderOpacity == 0.12)
    }
}
