# Publishing a preset

Copy [the Paper repository](../Examples/index.json). Each object in packages is the entire package. Host UTF-8 JSON under HTTPS at a direct URL. Compute `shasum -a 256 Examples/index.json` over the exact served bytes. Publish the digest through a separate authenticated channel. In Sources enter the URL and digest. A changed file requires verifying a new digest and replacing the source at the same URL. A pin authenticates bytes only to the extent you trust its origin.

Required keys follow the example, including empty arrays. An index contains name, summary and up to 500 packages within 2 MB. Use unique reverse-domain IDs with lowercase letters, digits, dots and hyphens. Use numeric major.minor.patch with no leading zeroes, up to six digits per part. Increment version for updates. Preserve ID, component and source URL. Use YYYY-MM-DD for date, a valid SF Symbol for icon, up to six HTTPS screenshots, a license identifier and a short changes summary. Declare minimumOS 26. Unknown components and higher floors are blocked.

Each component has one integer configuration value from 0 to 10. Set initial to its default. Type uses the key `type` for title scale, `spacing` adjusts vertical padding, and `corners` changes the tile radius. Ship data only. Install and enable are separate. Updates retain values. Reset uses the installed default.

Dependencies are up to 16 exact IDs. Queue dependencies manually in the same transaction or install them first. Enable prerequisites first. Disable dependents before deactivating a prerequisite. Cycles, missing requirements, conflicting active presets and excessive depth are rejected. Test your index with Index.parse and exercise upgrades and removal before publishing.

Direct uncompressed Debian Packages files are informational. No Release discovery, compressed indexes, package downloads, scripts or Debian dependency resolution.

The alternateIcon component is reserved for the bundled System source and app.athos.icon ID. Its configuration is an explicit choice of bundled assets with iOS as the authority. External sources cannot add icons, intents or executable integrations. The unsupported component is metadata only.
