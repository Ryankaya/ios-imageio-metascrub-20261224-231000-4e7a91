# MetaScrub — ImageIO photo privacy toolkit

A SwiftUI (MVVM) iOS app that shows what a photo reveals about you and strips it before sharing, using **ImageIO**.

## Feature: ImageIO
- `CGImageSourceCopyPropertiesAtIndex` reads EXIF, TIFF, GPS, IPTC and Apple maker-note dictionaries without decoding pixels. Every field is classified as location, device, timestamp, authorship or technical.
- `CGImageDestinationAddImageFromSource` rewrites the file with selected keys set to `kCFNull`. It also uses `kCGImageMetadataShouldExcludeGPS` and `kCGImageMetadataShouldExcludeXMP`. Orientation is preserved. The scrubbed file is re-read to prove the result.
- `CGImageSourceCreateThumbnailAtIndex` makes downsampled previews and resized copies straight from encoded data. `CGImageDestination` transcodes to JPEG, HEIC or PNG, with HEIC offered only where the device supports it.

## Tabs
1. **Inspect**: privacy exposure rating, GPS coordinate with Maps link, expandable fields per category.
2. **Scrub**: choose categories to remove, export, and compare before/after.
3. **Convert**: resize and re-encode with quality control and size comparison.

## Architecture
- `Models/`: value types (`PhotoReport`, `MetadataKind`, `ExportFormat`)
- `Services/`: stateless ImageIO code (`ImageMetadataService`, `ImageConversionService`)
- `ViewModels/`: `@MainActor` `ObservableObject`s (`PhotoSession`, `ScrubViewModel`, `ConvertViewModel`)
- `Views/`: SwiftUI rendering only

## Build
```
xcodegen generate
open MetaScrub.xcodeproj
```
iOS 16.2+, no special entitlements.

## Apple documentation
- ImageIO: https://developer.apple.com/documentation/imageio
- CGImageDestination: https://developer.apple.com/documentation/imageio/cgimagedestination
- CGImageSource: https://developer.apple.com/documentation/imageio/cgimagesource
- PhotosPicker: https://developer.apple.com/documentation/photosui/photospicker
