---
name: UI Test Automation
description: Umbrella router for UI test automation work. Use when writing, debugging, or reviewing XCUITest (XCUIAutomation) UI tests, including tests that interact with iOS system UI, permissions, notifications, Settings/SpringBoard, HealthKit, or sign-in sheets. Loads the matching specialized skill before you proceed.
---

# UI Test Automation

This is a router skill. Identify the task's UI-testing specialty, then load the matching skill by exact ID (via the `skill` tool in OpenCode or by reading `skill://<id>` in omp) **before** writing, editing, or debugging tests. Do not answer from this file alone when a route matches.

## Routes

| Task signals | Load this skill (exact ID) |
| --- | --- |
| XCUITest / XCUIAutomation tests driving built-in iOS system UI: TCC permission prompts, HealthKit authorization sheets, push/local notification banners, Settings or SpringBoard navigation, sign-in sheets; tasks needing system bundle identifiers or permission state setup/reset | `xcuitest-system-integrations` |

Always load by exact ID (`skill` tool in OpenCode, `skill://<id>` in omp). Specialized skills may set `metadata.opencode/autoinvoke: false` (and `disable-model-invocation: true` for omp) so they stay out of the model's advertised skill list and are loaded only through this router. They remain registered and loadable by ID.

## Rules

1. Match the task against the routes above and load every relevant skill.
2. Follow the loaded skill's workflow and read its supporting files when it directs you to.
3. If multiple specialties apply, load each matching skill.
4. If no route matches, continue with the project's existing testing conventions and patterns, and briefly note that no specialized skill matched.
5. When adding a new specialized UI-testing skill, register it here as a route instead of expanding this router with implementation details.
