//
//  MarsCrashView.swift
//  Martian
//
//  Created by Arifa Eva Celinia Candra on 08/08/26.
//

import SwiftUI

struct MarsCrashView: View {
    /// false = robot unconscious
    /// true = robot awake
    var isAwake: Bool

    @State private var debrisDropped = false
    @State private var robotBounce = false
    @State private var showCaption = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // MARK: - Background

                Image("14_mars_after_crash_background")
                    .resizable()
                    .scaledToFill()
                    .frame(
                        width: w,
                        height: h
                    )
                    .clipped()

                // MARK: - Robot

                ZStack {
                    Image(
                        isAwake
                            ? "04_robot_awake"
                            : "03_robot_unconscious"
                    )
                    .resizable()
                    .scaledToFit()
                    .frame(
                        width: 300,
                        height: 300
                    )
                    .scaleEffect(
                        robotBounce
                            ? 1.08
                            : 1.0
                    )

                    // Speech bubble appears when robot wakes up
                    if isAwake {
                        SpeechBubble(text: "...?")
                            .offset(
                                x: 110,
                                y: -120
                            )
                            .transition(
                                .opacity
                                    .combined(
                                        with: .scale(
                                            scale: 0.7
                                        )
                                    )
                            )
                    }
                }
                .position(
                    x: w * 0.45,
                    y: h * 0.62
                )

                // MARK: - System Caption

                if showCaption && !isAwake {
                    VStack {
                        Spacer()

                        CaptionBanner {
                            TypewriterText(
                                fullText:
                                    "BEEP... BOOP...\n" +
                                    "SYSTEM REBOOTING...\n"
                            )
                        }
                    }
                    .transition(
                        .opacity
                            .combined(
                                with: .move(
                                    edge: .bottom
                                )
                            )
                    )
                }
            }
            .animation(
                .easeInOut(duration: 0.35),
                value: showCaption
            )
            .animation(
                .easeInOut(duration: 0.35),
                value: isAwake
            )
            .onAppear {
                startCrashScene()
            }
            .onChange(of: isAwake) { _, newValue in
                if newValue {
                    wakeRobot()
                }
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Crash Scene

    private func startCrashScene() {
        // Reset states in case this view is shown again
        showCaption = false
        robotBounce = false

        // Debris animation
        withAnimation(.easeOut(duration: 0.6)) {
            debrisDropped = true
        }

        // Robot remains unconscious first.
        // After 1.5 seconds, the system banner appears.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 1.5
        ) {
            guard !isAwake else {
                return
            }

            withAnimation(.easeOut(duration: 0.4)) {
                showCaption = true
            }
        }
    }

    // MARK: - Wake Robot

    private func wakeRobot() {
        // Hide system message
        withAnimation(.easeInOut(duration: 0.3)) {
            showCaption = false
        }

        // Small bounce when waking up
        withAnimation(
            .spring(
                response: 0.35,
                dampingFraction: 0.4
            )
        ) {
            robotBounce = true
        }

        // Settle robot after bounce
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.35
        ) {
            withAnimation(
                .spring(
                    response: 0.3,
                    dampingFraction: 0.6
                )
            ) {
                robotBounce = false
            }
        }
    }

    // MARK: - Debris

    @ViewBuilder
    private func debrisPiece(
        _ name: String,
        size: CGFloat,
        rotation: Double,
        x: CGFloat,
        y: CGFloat
    ) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(
                width: size,
                height: size
            )
            .rotationEffect(
                .degrees(
                    debrisDropped
                        ? rotation
                        : rotation - 30
                )
            )
            .position(
                x: x,
                y: debrisDropped
                    ? y
                    : y - 60
            )
            .opacity(
                debrisDropped
                    ? 1
                    : 0
            )
            .animation(
                .easeOut(duration: 0.7),
                value: debrisDropped
            )
    }
}

#Preview {
    MarsCrashView(isAwake: false)
}
