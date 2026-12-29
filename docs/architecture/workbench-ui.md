# Flutter workbench UI and component system

Design intent: one UI on macOS, Windows, Linux and Web; no platform-native variants for the application interior. Figma's existing cross-platform workbench concept is the visual source; build reusable Flutter equivalents of Cross platform UIKit controls and semantic tokens, not hardcoded control lookalikes. Desktop window controls are the one native exception, rendered in their native platform placement; browser owns its chrome. Use a standalone window host adapter, not independent platform layouts.

## Layout

- **Workspace/session header:** project chooser / Open Folder, connected engine/host, target selector, live build/reload status, global actions, theme. Native window controls separate from content.
- **Left catalog:** workspace/project and engine selector; search stories/tags, filter chips, expandable tree of component/story groups, badges/status, recently used or favorites. Keyboard navigation, slash search, empty/loading/error/offline states.
- **Center preview:** current story breadcrumb and tags, viewport toolbar, zoom (fit/100%/custom), background swatches, grid size, alignment, resize, actual native/remote surface, frame metadata, screenshot action and build diagnostic overlay. Preserve target preview's own theme/environment independently from shell.
- **Right inspector:** typed arguments editor (text, boolean toggle, checkbox, numeric input/slider, select/multi-select, color, alignment/vector, enum, optional/null, nested object, read-only), Reset per arg / Reset all, fixture/environment, events, validation errors, source location, capabilities. Apply prop changes live and surface failure reason; no edit of project source unless explicit.
- **Bottom actions/logs:** ordered input/action events, clear/filter, build diagnostics and progress, timeline, timestamp/generation. Test tab displays passed/failed/running, expected/actual, screenshot diff metrics (threshold, changed pixels), side-by-side/overlay/heatmap, baseline approval explicit.
- **Global overlays:** open-folder/trust pairing, toolchain missing, search command palette, menus, dialog confirmations, preferences, reload fallback details, connection lost and recovery. Native app theme selection light/dark/system; store accessible preferences locally.

## Component package

Map Figma palette, spacing, typography, radii, border/elevation, icon assets and semantic status tokens into a shared Flutter package. Existing Figma library assets remain design system source; use theme modes, app-level reusable controls and layout primitives.

Families: Button variants, IconButton, SearchField, Input/SelectField, Toggle / Checkbox / Radio, Slider, Segment & Tabs, Badge, StatusDot/StatusLabel, tree row and sidebar item, panels/cards/empty-state, dialog/menus, tooltips, toast/banner/progress, key recorder/shortcuts, toolbar and window-controls wrapper, dropdown, diff viewer. Specialized preview alignment/checkerboard/history/argument row built from these primitives where possible without changing semantics.

Use accessible focus/hover/pressed/disabled/error/dark/light states, keyboard shortcuts with conflict handling and no dependency on pointer. Semantic labels for all icon-only controls; test screen reader and tab order with fixtures. Responsive layout: collapse sidebar/inspector into panes below width thresholds, keep preview visible, keyboard-accessible toggles, minimum sizes/scrolling and responsive web. Use same behavior and design tokens across all targets. No fake backend or placeholders treated as functional component acceptance.

## View states

Workspace none / scan / trust / unsupported / missing SDK / empty, catalog loaded/filter no match, selection story default/loading/empty/error/offline, prop invalid/focus/read-only, build running/failed/stale successful/retry, preview fit/scrolled/resized/theme/grid/background, test running/pass/fail and diff, native host unavailable/disconnect, keyboard focus/quick-search, explicit unsafe-action confirmation. Each state should have a fixture and both shell themes. Ensure the user can run the same story and compare UI across target environments without changing shell code.
