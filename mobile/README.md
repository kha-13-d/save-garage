# Unofficial iOS prototype

Create an iOS SwiftUI application target (iOS 16+) containing both Swift files. Add NSLocalNetworkUsageDescription to the target Info.plist with a description of local PS5 discovery. Build and sign using Xcode or a configured macOS build service. No signed build is provided.

On a physical device, allow local network access, connect to the same Wi-Fi as your PS5 and enter its private IPv4 address. Check console sends only the upstream discovery request over UDP 1006. A response is not authenticated and does not prove transfer compatibility. Unicast behavior must be verified on hardware; upstream uses broadcast, which may require additional iOS entitlement work.

Test timeout, cancellation, denied local network permission, malformed replies and backup export before proceeding. Do not delete console saves. Pairing, transfer, encryption and editing are not implemented. No CI or device tests have been run. GPL-3.0; see root LICENSE and NOTICE.
