# Moss Studio (iOS)

SwiftUI iPhone client (iOS 16+) for the [Moss Image Server](https://github.com/Bobbykelvin11/moss-image-server): generate images with MOSS-Image-SFT + the `moss_xvstyle` LoRA on **your own GPU server**. **Adults (18+) only.** Nothing runs on the phone.

- Bundle id `com.bobbymedia.mossstudio`, version 1.0.0 (build 1), unsigned IPA for Sideloadly / AltStore.
- Settings: server URL + token (token in the Keychain), Test connection, **Adult content** switch (ON = fully explicit; OFF = safe mode, LoRA 0).
- Create: prompt (trigger word added automatically), negative prompt, size presets, steps, guidance, LoRA strength, seed, count, live progress.
- Gallery stored inside the app: save to Photos, share, delete.
- Permanent, not-switchable protections: minor/under-18 wording filter (same as server), real-people name check, no uploads / img2img / face tools. 18+ confirmation on first launch.
- Setup tab: step-by-step guide with links to the Kaggle notebook, Colab and the Vast.ai script.

## Build
GitHub Actions (`.github/workflows/build-ipa.yml`, macos-15): `swift test` -> XcodeGen -> `xcodebuild archive CODE_SIGNING_ALLOWED=NO` -> verify Info.plist and arm64 -> `MossStudio.ipa` artifact.
