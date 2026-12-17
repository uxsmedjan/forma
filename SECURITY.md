# Security and privacy

Please use GitHub's private vulnerability reporting feature for security
issues. If the feature is unavailable, contact the maintainer privately.
Never include unredacted screenshots or private window titles. A minimal,
synthetic example is preferable.

## Trust boundaries

- The app needs Accessibility permission, which lets it read, move and resize
  windows in other apps. Grant it only to a build you trust.
- While edge snapping is on, the app observes mouse drags and releases. It
  registers only the global shortcuts you have assigned.
- The app has no server, account, analytics or update check. It stores its
  settings in the local preferences.
- The build uses an ad hoc signature. Build from a checkout you control.
