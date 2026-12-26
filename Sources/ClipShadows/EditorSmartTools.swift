import Foundation

extension EditorStore {
    var selectedHasAudio: Bool {
        guard let selectedClip else { return false }
        return media(for: selectedClip.mediaId)?.hasAudio == true
    }

    private func audioSource(for clip: TimelineClip) -> AudioSource? {
        guard let item = media(for: clip.mediaId), item.hasAudio,
              let url = resolveMediaURL(for: item.id) else { return nil }
        return try? AudioSource(url, duration: item.duration)
    }

    func removeDeadAirOnSelectedClip(thresholdDb: Double = -36, minSilence: Double = 0.55) {
        guard !busy, let clip = selectedClip, selectedHasAudio else {
            fail("Select a clip with sound to find pauses.")
            return
        }
        guard let source = audioSource(for: clip) else {
            fail("The audio is unavailable. Relink it in the media library, then find pauses again.")
            return
        }
        let projectID = project.id
        silenceReview = nil
        beginTool("Finding pauses…") {
            let analysis = try await AudioAnalysis.scan(source.url, start: clip.sourceStart, end: clip.sourceEnd,
                                                        threshold: thresholdDb, minimumPause: minSilence)
            try Task.checkCancellation()
            guard self.project.id == projectID, self.project.clips.contains(clip),
                  self.audioSource(for: clip) == source else {
                throw EditorError("The clip or its audio changed. Find pauses again.")
            }
            let review = SilenceReview(projectID: projectID, source: source, clip: clip, ranges: analysis.ranges)
            if review.removed >= self.project.frameDuration, !review.ranges.isEmpty {
                self.silenceReview = review
            } else {
                self.statusBanner = "No long pauses found in \(clip.name)"
            }
        }
    }

    func applySilenceReview(_ review: SilenceReview) {
        // A dismissed or spent sheet cannot act on, or dismiss, a later decision.
        guard !busy, silenceReview?.id == review.id else { return }
        silenceReview = nil
        let clip = review.clip
        guard project.id == review.projectID, let index = project.clips.firstIndex(of: clip),
              !review.ranges.isEmpty, audioSource(for: clip) == review.source else {
            fail("The clip or its audio changed. Find pauses again.")
            return
        }
        edit("Remove Silence") { project in
            project.shiftFollowing(clip, by: -review.removed)
            var cursor = clip.timelineStart
            var pieces: [TimelineClip] = []
            for (i, span) in review.ranges.enumerated() {
                var piece = clip
                piece.id = UUID()
                piece.timelineStart = cursor
                piece.sourceStart = span.start
                piece.sourceEnd = span.end
                if clip.endTransform != nil {
                    piece.transform = clip.transform(at: clip.timelineStart + (span.start - clip.sourceStart) / clip.speed)
                    piece.endTransform = clip.transform(at: clip.timelineStart + (span.end - clip.sourceStart) / clip.speed)
                }
                if i > 0 { piece.transitionIn = .cut; piece.fadeIn = 0 }
                if i < review.ranges.count - 1 { piece.fadeOut = 0 }
                pieces.append(piece)
                cursor += piece.timelineDuration
            }
            project.remapCaptions(from: clip, to: pieces)
            project.clips.replaceSubrange(index...index, with: pieces)
            selectClip(pieces.first?.id)
        }
        statusBanner = String(format: "Removed %.2f seconds of silence", review.removed)
    }

    func beginTool(_ label: String, operation: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        startResult()
        toolStatus = label
        isProcessingTool = true
        toolTask = Task {
            defer { isProcessingTool = false; toolTask = nil; toolStatus = "" }
            do { try await operation() }
            catch is CancellationError { statusBanner = "Cancelled" }
            catch {
                errorBanner = EditorError.explain(error, next: "Check that its files and their drive are available, then try again.")
                errorRecovery = (error as? EditorError)?.recovery
            }
            announceResult()
        }
    }

    /// Clears old messages, so a job can only announce its own.
    func startResult() {
        errorBanner = nil
        statusBanner = nil
        spokenError = nil
    }

    /// Shows a problem and speaks it. Pass `again: false` for one that can repeat by itself, such
    /// as a preview rebuilt after every edit: it is silent while the same message is still visible.
    func fail(_ message: String, again: Bool = true, recovery: ErrorRecovery? = nil) {
        let visible = errorBanner == message
        errorBanner = message
        errorRecovery = recovery
        spokenError = message
        if again || !visible { announcer.announce(message) }
    }

    /// Speaks how a job ended, once. The messages are visible but some disappear after 5 seconds.
    /// A problem that was already spoken, such as a failed save, is not repeated.
    func announceResult() {
        announcer.announce([errorBanner == spokenError ? nil : errorBanner, statusBanner].compactMap { $0 }.joined(separator: "\n"))
    }

    func generateAutoCaptions(style: CaptionStyle = .cleanBox, wordsPerCue: Int = 4, locale: String = "en-US") {
        guard let clip = transcriptionClip, let url = resolveMediaURL(for: clip.mediaId) else {
            fail("Select a clip with sound to transcribe.")
            return
        }
        beginTool("Transcribing on this Mac…") {
            let cues = try await SmartAutoTools.generateAutoCaptions(from: url, clip: clip, locale: locale,
                                                                     style: style, wordsPerCue: wordsPerCue)
            try Task.checkCancellation()
            guard self.project.clips.contains(clip) else { throw EditorError("The clip changed. Transcribe it again.") }
            guard !cues.isEmpty else { throw EditorError("No speech was found in this clip. Check its sound and the language, then try again.") }
            self.edit("Transcribe Clip") { project in
                project.captions.removeAll { $0.linkedClipID == clip.id }
                project.captions += cues
                project.captions.sort { $0.startTime < $1.startTime }
                self.selectCaption(cues.first?.id)
            }
            self.statusBanner = "Added \(cues.count) captions"
        }
    }
}
