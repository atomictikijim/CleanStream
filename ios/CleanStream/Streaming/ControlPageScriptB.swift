enum ControlPageScriptB {
    static let text = #"""
        button.disabled = unavailable || !available;
        button.classList.toggle('active', state.lens === button.dataset.lens);
      });

      if (typeof state.batteryLevel === 'number') {
        let text = 'Battery ' + state.batteryLevel + '%';
        if (state.batteryState === 'charging') text += ' · charging';
        else if (state.batteryState === 'full') text += ' · full';
        battery.textContent = text;
        const pluggedIn = state.batteryState === 'charging' || state.batteryState === 'full';
        battery.classList.toggle('low', state.batteryLevel <= 20 && !pluggedIn);
      } else {
        battery.textContent = 'Battery —';
        battery.classList.remove('low');
      }
      const heatText = { nominal: 'normal', fair: 'warm', serious: 'high, heat guard on', critical: 'very hot, heat guard on' };
      thermal.textContent = 'Heat ' + (heatText[state.thermal] || state.thermal || 'unknown');
      thermal.classList.toggle('hot', state.thermal === 'serious' || state.thermal === 'critical');
      error.textContent = '';
    }

    async function refresh() {
      try {
        const response = await fetch('state', { cache: 'no-store' });
        if (!response.ok) throw new Error('state ' + response.status);
        show(await response.json());
      } catch (e) {
        error.textContent = 'Phone not reachable. Keep CleanStream open.';
        battery.textContent = 'Battery —';
        battery.classList.remove('low');
        thermal.textContent = 'Heat —';
        thermal.classList.remove('hot');
      }
    }

    async function post(path, failureText) {
      error.textContent = '';
      try {
        const response = await fetch(path, { method: 'POST', cache: 'no-store' });
        if (!response.ok) throw new Error('status ' + response.status);
        show(await response.json());
      } catch (e) {
        error.textContent = failureText;
      }
    }

    function setZoom(factor) {
      const target = Math.min(Math.max(factor, state.minZoom), state.maxZoom);
      post('zoom?factor=' + encodeURIComponent(target.toFixed(3)), 'Zoom command failed. Check that CleanStream is open on the same network.');
    }

    zoomOut.addEventListener('click', () => setZoom(state.zoom - 0.25));
    zoomIn.addEventListener('click', () => setZoom(state.zoom + 0.25));
    document.getElementById('reset').addEventListener('click', () => setZoom(1));
    document.querySelectorAll('button[data-factor]').forEach(function (button) {
      button.addEventListener('click', () => setZoom(Number(button.dataset.factor)));
    });
    slider.addEventListener('change', () => setZoom(Number(slider.value)));

    profile.addEventListener('change', () => {
      post('profile?id=' + encodeURIComponent(profile.value), 'Profile change failed. Check that CleanStream is open.');
    });
    pauseButton.addEventListener('click', () => {
      post('pause?paused=' + (state.paused ? 'false' : 'true'), 'Pause command failed. Check that CleanStream is open.');
    });
    autoFocus.addEventListener('click', () => {
      post('focus?mode=auto', 'Focus command failed. Check that CleanStream is open.');
    });
    focusSlider.addEventListener('change', () => {
      post('focus?mode=locked&position=' + encodeURIComponent(Number(focusSlider.value).toFixed(3)), 'Focus command failed. Check that CleanStream is open.');
    });
    document.querySelectorAll('button[data-lens]').forEach(function (button) {
      button.addEventListener('click', () => {
        post('lens?name=' + encodeURIComponent(button.dataset.lens), 'Lens change failed. Check that CleanStream is open.');
      });
    });

    setInterval(refresh, 1000);
    refresh();
    
"""#
}
