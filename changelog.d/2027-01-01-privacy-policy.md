# Fixed (2027-01-01, the live picture asks no server outside)

- ObservANT's page told each viewer's browser to ask a Google server for its public address. The shipped
  `webrtc_settings.json` now names no STUN server, as the hosted app's never did. To view a camera across networks, name
  one yourself ([how](../docs/source/observant.md#the-live-page)).
- [PRIVACY.md](../PRIVACY.md), in German [PRIVACY.de.md](../PRIVACY.de.md), says what OmniAccelerANT and ObservANT store
  and send, and the winget manifests link it. Both pages are built from `privacy.toml`.
