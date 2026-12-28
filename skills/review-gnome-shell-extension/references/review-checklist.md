# GNOME Extension Review Checklist

Source: https://gjs.guide/extensions/review-guidelines/review-guidelines.html

Use this checklist when changing or reviewing code for extensions.gnome.org
(EGO). Consult the source page when review requirements may have changed.

## Lifecycle

- Check module imports and the extension's own `constructor()` before
  `enable()`. On GNOME Shell 44 and earlier, also check `init()`.
- Allow only static data and built-in JavaScript objects such as `Map` and
  `RegExp` during initialization. Do not create GObjects, connect signals,
  add main loop sources, or modify Shell before `enable()`.
- Create runtime objects, connect signals, add timers, and modify GNOME Shell
  from `enable()`.
- Undo everything from `enable()` in `disable()`: destroy widgets and objects,
  disconnect signals, remove main loop sources, clear dynamic module-level
  state, and restore any overridden Shell behavior.
- Remove every still-active GLib source in `disable()`, even if its callback
  normally returns `false` or `GLib.SOURCE_REMOVE`.

## Imports And Process Boundaries

- Do not import deprecated modules such as `ByteArray`, `Lang`, or `Mainloop`.
- Do not import `Gdk`, `Gtk`, or `Adw` in the GNOME Shell process
  (`extension.js`).
- Do not import `Clutter`, `Meta`, `St`, or `Shell` in the preferences process
  (`prefs.js`).
- Keep preferences code and Shell runtime code separated so their libraries do
  not conflict.

## Reviewability

- Keep JavaScript readable, consistently formatted, and reviewable.
- Do not ship minified, obfuscated, or poorly formatted generated code.
- TypeScript, if used, must be transpiled to readable JavaScript.
- Excessive logging is prohibited. Log only important messages and errors.
- Flag fundamentally broken extensions and those with no functionality or
  purpose. Report untested behavior separately.
- EGO rejects AI-generated submissions. AI assistance for learning and code
  completion is allowed. Authors should be able to explain their code.
  Check for nonexistent APIs, prompt comments, large amounts of unnecessary
  code, and inconsistent style. Report concrete evidence.

## Objects, Signals, And GObject Disposal

- Destroy all extension-created objects and widgets in `disable()`.
- Ensure `disable()` disconnects all signals the extension connected.
  Retain handler IDs when needed for manual disconnection.
- Avoid `GObject.Object.run_dispose()`. If it is truly required, add a comment
  explaining the concrete reason.

## Extension System And Subprocesses

- Avoid modifying, reloading, or interacting with other extensions or the
  extension system. Reviewers assess these interactions case by case and
  may reject them even if central to the extension.
- External scripts and binaries are strongly discouraged.
- Do not include binary executables or libraries.
- Spawn subprocesses carefully and make sure they exit cleanly.
- Scripts must use GJS unless required functionality is available only in
  another language. All scripts must use an OSI-approved license.
- Standalone GJS scripts should begin with `#!@GJS@ -m`.
- Installing dependencies through `pip`, `npm`, `yarn`, or similar tools must
  require explicit user action.
- Avoid privileged subprocesses. If unavoidable, use `pkexec` and never execute
  a user-writable file with elevated privileges.

## Privacy And User Data

- Do not use telemetry tools to track users and share their data online.
- Any clipboard access must be declared in the extension description.
- Do not share clipboard data with a third party without explicit user action.
- Do not ship default keyboard shortcuts that interact with clipboard data.

## Metadata

- Keep `metadata.json` well formed and limited to useful keys.
- Avoid name conflicts. Forks must have a unique name.
- `uuid` must follow the `extension-id@namespace` form. Both parts may contain
  only letters, digits, periods, underscores, and hyphens. The namespace
  must not be `gnome.org`.
- Keep the description reasonably concise and accurate.
- The `version` field is deprecated. EGO sets it internally.
- `shell-version` must list only stable releases and at most one development
  release. Do not claim support for future GNOME Shell versions.
- Only `user` and `unlock-dialog` are valid `session-modes` values. Omit
  the key when only `user` mode is used.
- Use only [valid donation keys](https://gjs.guide/extensions/overview/anatomy.html#donations)
  and omit `donations` when unused.
- Prefer a GitHub or GitLab repository URL where users can report issues.

## Session Modes

- Use `unlock-dialog` only when it is required for correct operation.
- Disconnect keyboard-event signals in `unlock-dialog` mode.
- Add a `disable()` comment explaining why `unlock-dialog` is needed.
- Do not selectively disable only parts of the extension.

## GSettings Schemas

- Schema IDs must use `org.gnome.shell.extensions` as their base.
- Schema paths must use `/org/gnome/shell/extensions` as their base.
- Include schema XML files in the extension ZIP.
- Name schema files as `<schema-id>.gschema.xml`.

## GResources

- Bundled Gio resource paths must start with `/org/gnome/Shell/Extensions/`.

## Legal And Distribution

- GNOME-hosted content, including metadata, media, and screenshots, must
  comply with the GNOME Code of Conduct.
- Do not promote national or international political agendas.
- Distribute the extension under terms compatible with GNOME Shell's
  `GPL-2.0-or-later` license.
- Attribute copied code from other extensions in distributed files.
- Do not include copyrighted or trademarked content without proof of
  express permission from the owner.

## Recommendations

- Avoid unnecessary files in submission ZIPs, such as build scripts,
  install scripts, `.po` or `.pot` files, unused media, or unrelated assets.
  Reviewers may reject excessive unnecessary data.
- Run a linter before submission.
- Prefer GNOME Human Interface Guidelines for preferences UI.
