//
//  TypedText.swift
//  Martian
//
//  A line the robot types out, and the motion the cards carrying one share.
//

import SwiftUI

// How a card types its line out, comes and goes, and sounds while it talks.
enum DialogueMotion {
    static let charactersPerSecond: Double = 60
    /// A tap on the card asks for the rest of the line sooner.
    static let rushedCharactersPerSecond: Double = 180
    static let entrance = Animation.spring(response: 0.42, dampingFraction: 0.82)
    static let actionsReveal = Animation.easeOut(duration: 0.22)

    // The robot's chatter bed, looped under the typing and faded out with it.
    static let voiceName = "Robot Talking"
    static let voiceExtension = "mp3"
    static let voiceVolume: Float = 0.5
    static let voiceFadeOut: TimeInterval = 0.2
}

extension AnyTransition {
    /// A talking card's in/out. The entrance is a plain fade because the card
    /// animates its own rise on appear; the exit is the whole motion.
    static var dialogueBox: AnyTransition {
        .asymmetric(
            insertion: .opacity,
            removal: .opacity.combined(with: .scale(scale: 0.96, anchor: .bottom))
        )
    }
}

private struct DialogueEntrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutScale) private var scale

    @State private var hasAppeared = false

    func body(content: Content) -> some View {
        content
            .transition(.dialogueBox)
            .opacity(hasAppeared ? 1 : 0)
            .scaleEffect(hasAppeared ? 1 : 0.96, anchor: .bottom)
            .offset(y: hasAppeared ? 0 : scale(20))
            .onAppear {
                withAnimation(reduceMotion ? nil : DialogueMotion.entrance) { hasAppeared = true }
            }
    }
}

extension View {

    /// Rises and fades the card in on its own, and carries the matching exit
    /// for whenever the parent animates the removal.
    func dialogueEntrance() -> some View {
        modifier(DialogueEntrance())
    }
}

/// Types a line out a character at a time, with the robot's chatter under it.
struct TypedText: View {
    let text: String

    var alignment: TextAlignment = .leading
    var typesOut: Bool = true
    var charactersPerSecond: Double = DialogueMotion.charactersPerSecond
    var speaksWhileTyping: Bool = true

    /// Reported upward so a card can hold its controls back until the line lands.
    var isComplete: Binding<Bool>? = nil

    /// Set by the card when it is tapped, and cleared here on every new line —
    /// the hurry is asked for one line at a time.
    var isRushed: Binding<Bool>? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var line = AttributedString()
    @State private var revealedCount = 0
    @State private var voice = LoopingSoundPlayer()

    private var frameAlignment: Alignment {
        switch alignment {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }

    /// The full line laid out invisibly holds the size, so the typed prefix
    /// wraps exactly where the finished line does and nothing reflows.
    var body: some View {
        ZStack(alignment: frameAlignment) {
            Text(line).hidden()

            Text(revealedLine)
                .frame(maxWidth: .infinity, alignment: frameAlignment)
        }
        .multilineTextAlignment(alignment)
        .task(id: text) { await typeOut() }
        .onDisappear { voice.stop(fadeDuration: DialogueMotion.voiceFadeOut) }
    }

    private var revealedLine: AttributedString {
        guard revealedCount < line.characters.count else { return line }
        let end = line.index(line.startIndex, offsetByCharacters: revealedCount)
        return AttributedString(line[line.startIndex ..< end])
    }

    // Parses the markdown once, then walks the caret across it.
    private func typeOut() async {
        line = (try? AttributedString(
            markdown: text,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(text)

        let total = line.characters.count
        guard typesOut, !reduceMotion, total > 0 else {
            revealedCount = total
            isComplete?.wrappedValue = true
            return
        }

        revealedCount = 0
        isComplete?.wrappedValue = false
        isRushed?.wrappedValue = false

        // Cancellation is how a line is cut short, so the chatter stops on the
        // way out of this function rather than at the end of the loop.
        if speaksWhileTyping {
            voice.start(
                DialogueMotion.voiceName,
                fileExtension: DialogueMotion.voiceExtension,
                volume: DialogueMotion.voiceVolume
            )
        }
        defer { voice.stop(fadeDuration: DialogueMotion.voiceFadeOut) }

        while revealedCount < total {
            // Read per character, so a tap mid-line speeds up what is left of it.
            let speed = isRushed?.wrappedValue == true
                ? DialogueMotion.rushedCharactersPerSecond
                : charactersPerSecond

            try? await Task.sleep(nanoseconds: UInt64(1_000_000_000 / max(speed, 1)))
            guard !Task.isCancelled else { return }
            revealedCount += 1
        }

        isComplete?.wrappedValue = true
    }
}
