# StealthxUI

StealthxUI is a client-side Luau library for Roblox. Build a window with tabs, searchable controls, dialogs, and notifications from a single `LocalScript`.

[Standalone file](dist/StealthxUI.luau) · [Module source](Module) · [Demo](examples/Demo.client.luau) · [MIT license](LICENSE)

## Installation

Choose one method to install a `ModuleScript` named `StealthxUI` in `ReplicatedStorage`. All three use the same API.

| Method | Steps |
| --- | --- |
| Roblox Studio model | Run `python build.py --model` from the repository root. Import `dist/StealthxUI.rbxmx` into `ReplicatedStorage` and keep all child modules in place. |
| Standalone file | Create a `ModuleScript` named `StealthxUI` and paste in the contents of [dist/StealthxUI.luau](dist/StealthxUI.luau). If your editor limits script length, use the Studio model. |
| Rojo | Map the [Module](Module) directory to `ReplicatedStorage.StealthxUI` in your project. Use [default.project.json](default.project.json) to build the library separately. |

## Quick start

Create a `LocalScript` in `StarterPlayer/StarterPlayerScripts`, paste in the example below, and press **Play**. Use **Right Ctrl** to show or hide the window and **Ctrl + K** to open search.

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StealthxUI = require(ReplicatedStorage:WaitForChild("StealthxUI"))

local window = StealthxUI:CreateWindow({ Title = "Settings" })
local tab = window:AddTab("General", "settings")
local panel = tab:AddLeftSection("Appearance")

panel:AddToggle("glass", {
    Title = "Translucent panels",
    Default = true,
    Callback = function(enabled)
        window:SetAcrylic(enabled)
    end,
})

panel:AddButton("Reset", function()
    window.Flags.glass:Reset()
    window:TopNotify("Settings restored")
end)
```

The [full demo](examples/Demo.client.luau) connects a slider to a progress bar, uses a dropdown to choose a message, and builds a settings tab the first time you open it.

## Working with controls

Each window has its own `Flags` table. Give each control that stores a value a unique name. For example, `panel:AddToggle("glass", ...)` registers the toggle as `window.Flags.glass`. If a section has a `SavePrefix`, the prefix becomes part of the flag name.

| Task | Example |
| --- | --- |
| Set a value and run its callback | `window.Flags.glass:SetValue(false)` |
| Read the current value | `window.Flags.glass.Value` |
| Add a section to the right column | `tab:AddRightSection("Preview")` |
| Add a full-width section | `tab:CreateSection("Display")` |
| Select a tab | `window:SelectTab("General")` |
| Open search | `window:OpenCommand()` |
| Show a notification | `window:TopNotify("Saved", 3)` |
| Show a local announcement | `window:ShowAnnouncement({ Title = "News", Content = "Ready" })` |
| Close the window and disconnect its events | `window:Unload()` |

### Load a tab on demand

Add this code below the quick start example. Passing a function to `AddTab` lets you defer building the controls until the tab is needed.

```luau
window:AddTab("Details", "list", function(page)
    local section = page:CreateSection("Display")
    section:AddSlider("opacity", {
        Title = "Transparency",
        Min = 0,
        Max = 0.85,
        Rounding = 2,
        Default = 0.28,
        Callback = function(value)
            window:SetAcrylicTransparency(value)
        end,
    })
end)
```

The tab builder runs once. Opening search or restoring a profile can also trigger it. Set `PreloadTabs = true` in `CreateWindow` to build tabs gradually at startup, or call `window:LoadAllTabs()` before reading all flags.

### Available controls

| Category | Section methods |
| --- | --- |
| Input | `AddButton`, `AddToggle`, `AddCheckbox`, `AddSlider`, `AddInput`, `AddTextarea`, `AddKeybind`, `AddColorPicker` |
| Selection | `AddDropdown`, `AddRadioGroup`, `AddToggleGroup`, `AddTabs`, `AddInputGroup` |
| Text and layout | `AddLabel`, `AddParagraph`, `AddDivider`, `AddSpacer`, `AddHStack`, `AddVStack`, `AddAccordion` |
| Data and status | `AddTable`, `AddPagination`, `AddStat`, `AddStats`, `AddBadge`, `AddBadges`, `AddProgressBar`, `AddAlert`, `AddEmpty`, `AddSkeleton` |
| Media | `AddImage`, `AddCodeView`, `AddViewport` |

See [Module/Controls](Module/Controls) for each control’s options and types. The [integration tests](tests/integration.luau) include examples from every category.

### Icons and assets

Use a built-in name such as `home`, `settings`, or `star`, or pass a Roblox asset ID. To register your own icon, call `StealthxUI.Icons.Register("inventory", assetId)` before building the UI. See [Assets.luau](Module/Core/Assets.luau) for the built-in symbols. Unknown names display as a dot.

## Migrating from version 2

- Version 3 uses local modules. Remove the old loader and chat service options from your scripts.
- `window:AddChatTab()` provides a local message view. Handle input with `OnSend(text, tab)`, respond to the refresh button with `OnFetch(tab)`, and display messages with `tab:AddMessage({ Text = "Hello" })`. The library does not send or poll for messages.
- Icons use text symbols or registered assets. The `bgAnimated` and `logoAnimated` options use local tweens. Set `BackgroundImage` to an asset ID to use your own image.
- Windows appear in `PlayerGui`. By default, a new window replaces any window with the same `Key`. The key defaults to the window title. Set `Singleton = false` to allow multiple windows with the same key.

## Networking and storage

Loading the library and running the demo require no application server, API key, or HTTP permissions. Roblox still loads fonts, images, and thumbnails through its asset services. Set `User = { Anonymous = true }` to hide the player’s name and skip the thumbnail request.

- Call `window:ShowAnnouncement(options)`, `window:TopNotify(options)`, or `window.Notify.success("Saved")` from your own code. The library does not poll feeds or receive owner messages. The old polling method and URL options have been removed.
- Chat displays messages supplied by your app. Your callbacks decide what happens when someone sends a message or refreshes the tab.
- Use Roblox asset IDs or Roblox asset URIs for images. HTTP downloads and caching have been removed. Local image files, disk profiles, and clipboard actions require host support.
- `BuildConfigSection` hides profile management when file access is unavailable. On supported hosts, call `SaveConfig(name)`, `LoadConfig(name)`, or `LoadAutoloadConfig()` after registering your tabs.

## Development

| Path | Purpose |
| --- | --- |
| [Module/init.luau](Module/init.luau) | Public API and active windows |
| [Module/Core](Module/Core) | UI elements, assets, input, dialogs, storage, and localization |
| [Module/Window](Module/Window) | Window lifecycle, tabs, header, search, and profiles |
| [Module/Controls](Module/Controls) | Individual controls and their registration in `Section.luau` |
| [build.py](build.py) | Bundles modules in dependency order |
| [tests](tests) | Roblox service mocks, API checks, and demo tests |

### Build and test

The build uses Python 3.9 or later and the standard library. Run these commands from the repository root to build the standalone file, check that it matches the source, and verify the API declarations.

```sh
python build.py
python build.py --check
python tests/run.py --static
```

To build the Studio model as well, run `python build.py --model`. Verify both outputs with `python build.py --model --check`. Git ignores the generated model in `dist/`.

To run the full test suite, put the Luau CLI on your `PATH` or set the `LUAU` environment variable to the executable path.

```sh
python tests/run.py
```

The tests run the modular source and standalone bundle separately with local mocks. Before a release, open the demo in Studio and check desktop and mobile layouts, touch input, icons, and animations.

### Contributing

Edit the source in `Module/`. To add a control, follow [Button.luau](Module/Controls/Button.luau) and register it in [Section.luau](Module/Controls/Section.luau). Keep static imports at the top of each file using the form `local Button = require(script.Parent.Button)`. The builder checks for missing dependencies, circular imports, and unused modules.

Add a test for the new behavior, format the code with `stylua Module examples tests`, then rebuild and run the tests. Include the updated standalone file in your changes so users can use it immediately.

## License

StealthxUI is available under the [MIT License](LICENSE). Roblox assets referenced by ID remain subject to their owners’ permissions.
