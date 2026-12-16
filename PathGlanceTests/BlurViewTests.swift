import Testing
@testable import PathGlance

@Suite("One blur for the header and footer containers")
struct BlurViewTests {
    @Test func theHeadersBlurIsAtTheTopAndOnTheFootersAtTheBottomAndOff() {
        let header = BlurSetting.header(effect: .custom, strength: 0.25)
        let footer = BlurSetting.footer(effect: .custom, headerStrength: 0.25)
        #expect(header.edge == .top && header.isOn, "A header blurs by default")
        #expect(
            footer.edge == .bottom && !footer.isOn,
            "A footer is clear by default (the owner, 2026-12-11 and 2026-12-13)"
        )
        #expect(
            !header.edge.isReversed && footer.edge.isReversed,
            "The footer's is the header's upside down"
        )
        #expect(BlurSetting.headerIsOnByDefault && !BlurSetting.footerIsOnByDefault)
    }

    @Test func offDrawsNothingWhateverTheEffectOrReduceTransparency() {
        for effect in HeaderEffect.allCases {
            for reduce in [false, true] {
                let footer = BlurSetting.footer(effect: effect, headerStrength: 0.25)
                #expect(
                    footer.drawing(
                        reduceTransparency: reduce,
                        inScrollBar: true
                    ) == HeaderEffect.Drawing(),
                    "Clear: not even solid"
                )
                let header = BlurSetting.header(effect: effect, strength: 0.25, isOn: false)
                #expect(
                    header.drawing(
                        reduceTransparency: reduce,
                        inScrollBar: true
                    ) == HeaderEffect.Drawing()
                )
            }
        }
    }

    @Test(
        arguments: [
            (HeaderEffect.system, false, true, HeaderEffect.Drawing(systemEdge: true)),
            (.system, false, false, HeaderEffect.Drawing(customFade: true)),
            (.custom, false, true, HeaderEffect.Drawing(customFade: true)),
            (.custom, false, false, HeaderEffect.Drawing(customFade: true)),
            (.system, true, true, HeaderEffect.Drawing(solid: true)),
            (.custom, true, false, HeaderEffect.Drawing(solid: true)),
        ] as [(HeaderEffect, Bool, Bool, HeaderEffect.Drawing)]
    )
    func onItDrawsOneEffectAndApplesOnlyInAScrollViewsBar(
        effect: HeaderEffect,
        reduce: Bool,
        inBar: Bool,
        expected: HeaderEffect.Drawing
    ) {
        // Apple's effect is drawn by the system only under a scroll view's bar of controls;
        // elsewhere (a footer over a whole screen) the custom fade stands in for it.
        let setting = BlurSetting(
            edge: .bottom,
            isOn: true,
            effect: effect,
            strength: 0.25
        )
        #expect(setting.drawing(reduceTransparency: reduce, inScrollBar: inBar) == expected)
    }

    @Test func theFooterTakesTheHeadersStrengthUnlessItKeepsItsOwnAndEitherIsClamped() {
        #expect(BlurSetting.footer(effect: .custom, headerStrength: 0.9).strength == 0.9)
        #expect(
            BlurSetting.footer(
                effect: .custom,
                headerStrength: 0.9,
                ownStrength: 0.6
            ).strength == 0.6
        )
        #expect(
            BlurSetting.header(effect: .custom, strength: 9).strength == HeaderBlur.range.upperBound
        )
        #expect(
            BlurSetting.header(effect: .custom, strength: 1.1).style(.standard).maxBlur == 1.1,
            "The strength reaches the fade"
        )
    }
}
