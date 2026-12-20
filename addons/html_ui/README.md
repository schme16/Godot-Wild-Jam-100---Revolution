# HTML UI for stock Godot

HTML and CSS UI (`HtmlView`, `HtmlElement`, `HtmlScreenStack`, `HtmlComponent`) for a stock Godot 4.8 editor, as a
GDExtension ported from `modules/html_ui` of the [Godot WebGPU fork](https://github.com/Shane-Gadsby/godotwebgpu).

## Install

Copy this folder to `addons/html_ui` in your project and restart the editor.

Built for Linux x86_64, Windows x86_64 and web (wasm32, with and without threads), debug and release. Web exports need
the export preset's **Extensions Support** on. There are no macOS libraries.

The Windows libraries are cross-compiled with mingw: `scons platform=windows use_mingw=yes target=editor`, then
again with `target=template_debug` and `target=template_release`.

## Differences from the fork

GDExtension cannot add members to stock classes, so:

- On the Compatibility renderer (web exports) the viewport of an `HtmlView` is made transparent, with the clear
  colour drawn behind it: stock's opaque viewports have too little alpha for blurs. A viewport with an active
  `Camera3D` is left alone, and blurs band there. Project setting
  `html_ui/rendering/transparent_viewport_in_compatibility` turns it off.
- There is no `HtmlElement` method or property on stock nodes; reach the view from an element with `get_view()`.
- Page expressions find engine singletons by name.
- A view with `sandbox` on runs no page expressions: stock Godot cannot filter what an expression calls.
- A method of the model cannot be called in the same expression as a `format_*()` helper.
- `HtmlElement.burst()` does nothing but report it.

Not in this version: `Theme.stylesheet` and stylesheet links, screen reader support, `HtmlView3D` and
`HtmlPointer3D`, the UI tester and recorder, Lottie, and Project Settings' theme variant signals.

`tests/parity.sh` compares what the two draw, fixture by fixture.

## Web exports

A stock web export compiles a shader the first time something is drawn with it and waits, which in Windows browsers
takes about a second for each of the large ones. So when the first `HtmlView` enters the tree of a web export, a hidden
page draws every painter effect once, while the game is still loading. The project setting
`html_ui/web/warm_up_shaders` turns this off.

