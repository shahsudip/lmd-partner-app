# Video Verification Report

## Capture provenance

- APK shown: prior evaluation build, version 1.0.1+2, package `com.twwios.lmdpartner.dev.lmd_partner`
- Installed APK SHA-256 at capture: `EC60571E83F892FE648172827ED163F2D4151BDBEAAF4BC8CD6489E184F285AE`
- Captured from the authorized Xiaomi Mi A3 (ADB serial `2b03eb5d8351`) using Scrcpy 5.0.1 built-in recording.
- Capture used H.264, no audio, and a 30 FPS maximum.
- The recording shows accessible home, partner login, empty required-field validation, and return home. No credentials were entered, no protected workflow was bypassed, and no backend success is represented.
- This video predates the security-fix candidate and is not evidence for the current primary APK. No fresh candidate recording has been captured.

## Existing previous-build video

- File: `Athwin_LMD_Partner_Application_Demo.mp4`
- Duration: 55.03 seconds
- Resolution/aspect: 720 x 1560 (original portrait aspect preserved)
- Video: H.264 Main, yuv420p, constant 30 FPS
- MP4 faststart: verified; `moov` atom precedes `mdat`
- Full FFmpeg decode: passed
- Size: 544,076 bytes
- SHA-256: `4DC0B4E2A7E0736CD04B93A22FFDD2030E6885E19E15ABBC3F9D49FC20C924D0`

## Playback

- VLC: playback verified; the player displayed the final file at 00:12 of 00:55.
- Chrome: opening the local MP4 returned “Forbidden. File does not reside within a trusted folder.” The restriction was not bypassed; browser playback remains unverified.

The previous-build 88-second video and the separately archived earlier short recording were preserved. A fresh recording of the security-fix candidate remains pending; no current-candidate demo is claimed. Scrcpy 5.0.1 exposes recording through its startup `--record` option, not an in-window control ([official recording documentation](https://github.com/Genymobile/scrcpy/blob/v5.0.1/doc/recording.md)). No desktop recording was used.
