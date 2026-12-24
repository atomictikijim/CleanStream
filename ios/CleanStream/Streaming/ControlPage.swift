enum ControlPage {
    static let html = head + ControlPageScriptA.text + ControlPageScriptB.text + tail

    private static let head = #"""
    <!doctype html>
    <html lang="en">
    <head>
    <meta charset="utf-8">
    <title>CleanStream controls</title>
    <style>
      :root { color-scheme: dark; }
      body { margin: 0; padding: 10px 12px 16px; background: #161616; color: #eee; font: 13px -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }
      h1 { margin: 0 0 4px; font-size: 14px; font-weight: 600; }
      h2 { margin: 10px 0 4px; font-size: 11px; font-weight: 600; color: #bbb; text-transform: uppercase; letter-spacing: 0.04em; }
      .row { display: flex; align-items: center; gap: 8px; margin-bottom: 6px; }
      button { flex: 1; min-height: 34px; border: 1px solid #444; border-radius: 8px; background: #262626; color: #eee; font: inherit; font-weight: 600; cursor: pointer; }
      button:hover { background: #363636; }
      button:disabled { opacity: 0.4; cursor: default; }
      button.active { border-color: #4caf50; background: #1f3322; }
      select { flex: 1; min-height: 34px; border: 1px solid #444; border-radius: 8px; background: #262626; color: #eee; font: inherit; }
      input[type=range] { width: 100%; margin: 0; }
      #phase { font-weight: 600; }
      #status, #battery, #thermal, #focusStatus, #stats, #quality { color: #aaa; font-variant-numeric: tabular-nums; }
      #battery.low, #thermal.hot, #quality.warn { color: #ff8a65; }
      #error { color: #ff8a65; min-height: 18px; margin-top: 4px; }
    </style>
    </head>
    <body>
    <h1>CleanStream controls</h1>
    <div id="phase">Ready</div>
    <div id="stats">—</div>
    <div id="quality"></div>
    <h2>Stream</h2>
    <div class="row">
      <select id="profile" aria-label="Profile"></select>
      <button id="pause" type="button">Pause</button>
    </div>
    <h2>Zoom</h2>
    <div class="row">
      <button id="out" type="button" aria-label="Zoom out">−</button>
      <button id="reset" type="button">1×</button>
      <button id="in" type="button" aria-label="Zoom in">+</button>
    </div>
    <div class="row">
      <input id="slider" type="range" min="1" max="5" step="0.25" value="1" aria-label="Zoom">
    </div>
    <div class="row">
      <button class="preset" data-factor="1" type="button">1×</button>
      <button class="preset" data-factor="2" type="button">2×</button>
      <button class="preset" data-factor="3" type="button">3×</button>
    </div>
    <div id="status">Zoom 1×</div>
    <h2>Focus</h2>
    <div class="row">
      <button id="autoFocus" type="button">Auto focus</button>
    </div>
    <div class="row">
      <input id="focusSlider" type="range" min="0" max="1" step="0.01" value="0.5" aria-label="Focus distance">
    </div>
    <div id="focusStatus">Auto focus</div>
    <h2>Lens</h2>
    <div class="row">
      <button data-lens="wide" type="button">Wide</button>
      <button data-lens="ultraWide" type="button">Ultra-wide</button>
    </div>
    <div id="battery">Battery —</div>
    <div id="thermal">Heat —</div>
    <div id="error"></div>
    <script>
"""#

    private static let tail = #"""
</script>
    </body>
    </html>
"""#
}
