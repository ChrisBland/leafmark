# Field recording notes

For the dawn chorus session, keep one lossless master and a smaller listening copy of each take.

```mermaid
flowchart LR
    A[Field recorder] --> B[WAV master]
    B --> C[Listening copy]
    B --> D[Archive]
```

## Before the first take

- [x] Set the recorder to **48 kHz**.
- [x] Record **60 seconds** of ambient sound.
- [ ] Note the location and take number.

## Estimate the recording size

For uncompressed PCM, the file size in bytes is approximately $f_s \times t \times c \times b$, where $f_s$ is the sample rate, $t$ is the duration in seconds, $c$ is the channel count, and $b$ is the bytes per sample.

```swift
let samplesPerSecond = 48_000
let bytesPerMinute = samplesPerSecond * 60 * 2 * 3
```

> [!TIP]
> A one-minute stereo take at 24 bits per sample uses about 17.3 MB before the file header.
