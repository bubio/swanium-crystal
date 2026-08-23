# Tool layout

- `common/`: host-independent Crystal helpers used by the macOS and Windows
  integration checks.
- `linux/`: Linux-only build, window-system verification, packaging, and
  desktop integration files.
- `macos/`: macOS app-bundle, SDL, signing, and packaging helpers.
- `windows/`: Windows build, icon, and ZIP packaging helpers.

The CI workflows watch only the relevant platform directory. Changes to
`common/` run macOS and Windows CI; Linux CI watches only `linux/`.
