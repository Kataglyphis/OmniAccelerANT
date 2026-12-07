/// The meta tag `package-observant.sh` stamps into the board's index.html; the page reads it before the rail is built.
const String observantHostMeta = 'omni-host';

/// Its content on the board page.
const String observantHostValue = 'observant';

/// Native builds are never served by ObservANT.
bool get servedByObservant => false;
